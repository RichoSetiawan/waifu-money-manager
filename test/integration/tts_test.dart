import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/features/characters/application/bundled_voice.dart';
import 'package:aegis_ledger/features/characters/data/character_repository.dart';
import 'package:drift/native.dart';

import 'package:aegis_ledger/features/characters/application/character_voice.dart';
import 'package:aegis_ledger/features/characters/domain/character_models.dart';
import 'package:aegis_ledger/platform/tts/tts_engine.dart';
import 'package:aegis_ledger/platform/tts/tts_model_store.dart';
import 'package:aegis_ledger/platform/tts/voice_dsp.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Fake engine: a sine at a fixed pitch, so the whole pipeline (install,
/// calibration, params, DSP, cache) is testable without native code.
class _SineEngine implements TtsEngine {
  _SineEngine({this.hz = 260, this.fail = false, this.speakerHz});
  final double hz;
  final bool fail;

  /// Per-speaker pitch for a fake multi-speaker model.
  final List<double>? speakerHz;
  var calls = 0;
  final speeds = <double>[];
  final langs = <String?>[];
  final texts = <String>[];
  final sids = <int>[];

  @override
  Future<int> numSpeakers(TtsModelInfo model) async => speakerHz?.length ?? 1;

  @override
  Future<TtsAudio> synthesize(TtsModelInfo model, String text,
      {int speakerId = 0, double speed = 1, String? lang, int steps = 5}) async {
    calls++;
    speeds.add(speed);
    langs.add(lang);
    texts.add(text);
    sids.add(speakerId);
    if (fail) throw StateError('native crash');
    final hz = speakerHz?[speakerId] ?? this.hz;
    const rate = 22050;
    final n = (rate * 0.6 / speed).round();
    final s = Float32List(n);
    for (var i = 0; i < n; i++) {
      s[i] = 0.4 * (i % (rate / hz) < (rate / hz) / 2 ? 1 : -1); // square wave
    }
    return TtsAudio(s, rate);
  }

  @override
  Future<void> dispose() async {}
}

List<int> modelArchive({String top = 'vits-test', Map<String, List<int>> extra = const {}, bool tokens = true, int onnx = 1}) {
  final a = Archive();
  for (var i = 0; i < onnx; i++) {
    a.add(ArchiveFile.bytes('$top/model$i.onnx', [1, 2, 3]));
  }
  if (tokens) a.add(ArchiveFile.string('$top/tokens.txt', 'a 1\n'));
  a.add(ArchiveFile.string('$top/model0.onnx.json',
      '{"audio":{"sample_rate":22050},"num_speakers":1,"espeak":{"voice":"id"}}'));
  a.add(ArchiveFile.string('$top/espeak-ng-data/id_dict', 'x'));
  for (final e in extra.entries) {
    a.add(ArchiveFile.bytes(e.key, e.value));
  }
  return BZip2Encoder().encodeBytes(TarEncoder().encodeBytes(a));
}

List<int> supertonicArchive() {
  final a = Archive();
  for (final g in ['duration_predictor', 'text_encoder', 'vector_estimator', 'vocoder']) {
    a.add(ArchiveFile.bytes('st/$g.int8.onnx', [1]));
  }
  a.add(ArchiveFile.string('st/tts.json', '{}'));
  a.add(ArchiveFile.bytes('st/unicode_indexer.bin', [0]));
  a.add(ArchiveFile.bytes('st/voice.bin', [0]));
  return BZip2Encoder().encodeBytes(TarEncoder().encodeBytes(a));
}

CharacterProfile profile(String id, double hz, {CharacterGender gender = CharacterGender.female}) => CharacterProfile(
      packId: 'p',
      id: id,
      displayName: id,
      franchise: 'f',
      gender: gender,
      addressSpeech: const {'ja': '先生'},
      traits: const [],
      supportedTiers: const [AffectionTier.neutral],
      addressAs: 'kamu',
      themeColor: 0,
      accentColor: 0,
      voice: VoiceProfile(basePitchHz: hz, speed: 1, brightness: 0.5),
    );

void main() {
  late Directory tmp;
  late TtsModelStore store;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('aegis_tts_');
    store = TtsModelStore(Directory(p.join(tmp.path, 'tts')));
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  File write(String name, List<int> bytes) => File(p.join(tmp.path, name))..writeAsBytesSync(bytes);

  group('model import (security & atomicity)', () {
    test('valid .tar.bz2 installs, strips the top folder and reads metadata', () async {
      final info = await store.install(write('m.tar.bz2', modelArchive()));
      expect(p.basename(info.modelFile), 'model0.onnx');
      expect(info.language, 'id');
      expect(info.sampleRate, 22050);
      expect(info.dataDir, isNotNull);
      expect((await store.active())!.id, 'model0');
    });

    test('path traversal, symlinks, missing or ambiguous files are rejected', () async {
      Future<void> rejects(List<int> bytes, String name, Matcher msg) => expectLater(
          store.install(write(name, bytes)), throwsA(isA<TtsModelFailure>().having((e) => e.message, 'message', msg)));

      await rejects(modelArchive(extra: {'vits-test/../../evil.txt': [1]}), 'a.tar.bz2', contains('tidak aman'));
      final link = Archive()
        ..add(ArchiveFile.bytes('m/model.onnx', [1]))
        ..add(ArchiveFile.string('m/tokens.txt', 'a'))
        ..add(ArchiveFile.symlink('m/espeak-ng-data', '/etc'));
      await rejects(TarEncoder().encodeBytes(link), 'b.tar', contains('Link'));
      await rejects(modelArchive(tokens: false), 'c.tar.bz2', contains('tokens.txt'));
      await rejects(modelArchive(onnx: 2), 'd.tar.bz2', contains('tepat satu'));
      await rejects([1, 2, 3, 4], 'e.tar.bz2', contains('Format'));
      expect(File(p.join(tmp.path, 'evil.txt')).existsSync(), isFalse);
      expect(File(p.join(tmp.path, 'tts', 'evil.txt')).existsSync(), isFalse);
    });

    test('decompression bombs are stopped at the limit', () async {
      final small = TtsModelStore(Directory(p.join(tmp.path, 'tts2')), maxExtractedBytes: 1024 * 1024);
      final bomb = modelArchive(extra: {'vits-test/padding.bin': List.filled(4 * 1024 * 1024, 0)});
      expect(bomb.length, lessThan(64 * 1024), reason: 'tiny archive, huge content');
      await expectLater(small.install(write('bomb.tar.bz2', bomb)),
          throwsA(isA<TtsModelFailure>().having((e) => e.message, 'message', contains('terlalu besar'))));
    });

    test('a failed import never damages the installed model', () async {
      final first = await store.install(write('ok.tar.bz2', modelArchive()));
      await expectLater(store.install(write('bad.tar.bz2', modelArchive(tokens: false))), throwsA(isA<TtsModelFailure>()));
      final still = await store.active();
      expect(still!.dir, first.dir);
      expect(File(still.modelFile).existsSync(), isTrue);
      expect(Directory(store.root.path).listSync().where((e) => p.basename(e.path).startsWith('.staging')), isEmpty);
    });
  });

  group('character voice service', () {
    test('install calibrates the base pitch; characters get distinct cached voices', () async {
      final engine = _SineEngine(hz: 250);
      final svc = CharacterVoiceService(engine: engine, models: store, cacheRoot: () async => tmp);
      final info = await svc.installModel(write('m.tar.bz2', modelArchive()));
      expect(info.baseHz, closeTo(250, 10));

      final high = await svc.speak(profile('kiana', 310), 'Halo Captain!');
      final low = await svc.speak(profile('andersen', 115), 'Halo Captain!');
      expect(high, isNotNull);
      expect(low, isNotNull);
      expect(high!.path, isNot(low!.path));
      double pitchOf(File f) {
        final b = f.readAsBytesSync();
        final pcm = ByteData.sublistView(b, 44);
        final s = Float32List(pcm.lengthInBytes ~/ 2);
        for (var i = 0; i < s.length; i++) {
          s[i] = pcm.getInt16(i * 2, Endian.little) / 32768;
        }
        return VoiceDsp.estimatePitchHz(s, 22050)!;
      }

      expect(pitchOf(high), greaterThan(pitchOf(low) * 1.5));

      final calls = engine.calls;
      final again = await svc.speak(profile('kiana', 310), 'Halo Captain!');
      expect(again!.path, high.path);
      expect(engine.calls, calls, reason: 'served from cache');
    });

    test('engine failure → null (caller falls back to babble); broken model is removed', () async {
      final ok = CharacterVoiceService(engine: _SineEngine(), models: store, cacheRoot: () async => tmp);
      await ok.installModel(write('m.tar.bz2', modelArchive()));
      final broken = CharacterVoiceService(engine: _SineEngine(fail: true), models: store, cacheRoot: () async => tmp);
      expect(await broken.speak(profile('x', 260), 'Halo'), isNull);

      await expectLater(broken.installModel(write('m2.tar.bz2', modelArchive())), throwsA(isA<TtsModelFailure>()));
      expect(await store.active(), isNull);
    });

    test('cache is bounded (LRU prune)', () async {
      final svc = CharacterVoiceService(engine: _SineEngine(), models: store, cacheRoot: () async => tmp, maxCacheBytes: 60 * 1024);
      await svc.installModel(write('m.tar.bz2', modelArchive()));
      for (var i = 0; i < 12; i++) {
        await svc.speak(profile('x', 260), 'Kalimat nomor $i');
      }
      await svc.pruneCache();
      var total = 0;
      for (final f in Directory(p.join(tmp.path, 'tts_cache')).listSync().whereType<File>()) {
        total += f.lengthSync();
      }
      expect(total, lessThanOrEqualTo(60 * 1024));
    });
  });

  group('multilingual multi-speaker (Supertonic) — Japanese voice, Indonesian subtitle', () {
    const femaleHz = [231.0, 248.0, 226.0, 251.0, 176.0];
    const maleHz = [150.0, 97.0, 120.0, 133.0, 93.0];

    test('detects Supertonic, calibrates every speaker, maps characters by gender and pitch', () async {
      final engine = _SineEngine(speakerHz: [...femaleHz, ...maleHz]);
      final svc = CharacterVoiceService(engine: engine, models: store, cacheRoot: () async => tmp);
      final info = await svc.installModel(write('st.tar.bz2', supertonicArchive()));
      expect(info.isSupertonic, isTrue);
      expect(info.speaks('ja'), isTrue);
      expect(info.speaks('id'), isTrue);
      expect(info.numSpeakers, 10);
      expect(info.speakerHz!.length, 10);
      expect(info.speakerHz![1], closeTo(248, 12));
      expect(info.speakerHz![6], closeTo(97, 8));
      expect(engine.langs.toSet(), {'id'}, reason: 'calibrated in Indonesian');

      final andersen = profile('andersen', 115, gender: CharacterGender.male);
      final guard = profile('guard', 140, gender: CharacterGender.male);
      final kiana = profile('kiana', 310);
      final sidAndersen = CharacterVoiceService.speakerFor(andersen, info)!;
      final sidGuard = CharacterVoiceService.speakerFor(guard, info)!;
      final sidKiana = CharacterVoiceService.speakerFor(kiana, info)!;
      expect(info.speakerHz![sidAndersen], lessThan(CharacterVoiceService.femaleHz));
      expect(info.speakerHz![sidGuard], lessThan(CharacterVoiceService.femaleHz));
      expect(sidAndersen, isNot(sidGuard));
      expect(info.speakerHz![sidKiana], greaterThanOrEqualTo(CharacterVoiceService.femaleHz));
      // Real voices: pitch is only fine-tuned.
      expect(CharacterVoiceService.paramsFor(andersen, info).pitch, inInclusiveRange(0.88, 1.12));
    });

    test('the roster spreads over the speakers; identical voice settings share one', () async {
      final engine = _SineEngine(speakerHz: [...femaleHz, ...maleHz]);
      final svc = CharacterVoiceService(engine: engine, models: store, cacheRoot: () async => tmp);
      final info = await svc.installModel(write('st.tar.bz2', supertonicArchive()));
      final roster = [
        for (final (id, hz) in [
          ('yuuka', 300.0), ('hoshino', 270.0), ('wakamo', 255.0), ('rapi', 250.0), ('anis', 290.0),
          ('marian', 245.0), ('maria', 245.0), ('topaz', 280.0), ('kiana', 310.0),
        ])
          profile(id, hz),
        profile('andersen', 115, gender: CharacterGender.male),
      ];
      int sid(String id) => CharacterVoiceService.speakerFor(roster.firstWhere((p) => p.id == id), info, roster: roster)!;
      expect(sid('maria'), sid('marian'));
      // The deepest female speakers (below the median) are not used: no
      // female voice ends up deeper than the median female speaker.
      final femaleCal = [for (final s in info.speakerFemale!.indexed) if (s.$2) info.speakerHz![s.$1]]..sort();
      final floor = femaleCal[femaleCal.length ~/ 2];
      for (final p in roster.where((p) => p.gender == CharacterGender.female)) {
        final params = CharacterVoiceService.paramsFor(p, info, roster: roster);
        expect(info.speakerHz![params.speakerId] * params.pitch, greaterThanOrEqualTo(floor * 0.95), reason: p.id);
      }
      expect(sid('kiana'), isNot(sid('marian')));
      expect(info.speakerHz![sid('andersen')], lessThan(CharacterVoiceService.femaleHz));
    });

    test('Japanese speech is assembled from the same pieces as the subtitle and cached per piece', () async {
      final engine = _SineEngine(speakerHz: [...femaleHz, ...maleHz]);
      final svc = CharacterVoiceService(engine: engine, models: store, cacheRoot: () async => tmp);
      final info = await svc.installModel(write('st.tar.bz2', supertonicArchive()));
      final yuuka = profile('yuuka', 300);
      const line = DialogueLine(
        id: 'income.friendly',
        context: 'income',
        tier: AffectionTier.friendly,
        text: 'Bagus, {address}!',
        tone: Tone.praise,
        expression: 'happy',
        speech: {'ja': 'いいですね、{address}！'},
      );
      const open = DialogueFragment(
          id: 'open.1', slot: FragmentSlot.open, tier: AffectionTier.neutral, text: 'Hmm.', speech: {'ja': 'ふむ。'});
      const close = DialogueFragment(id: 'close.1', slot: FragmentSlot.close, tier: AffectionTier.neutral, text: 'Lanjut.');
      const composed = ComposedLine(line, open: open, close: close);

      final req = speechRequestFor(
          composed: composed, subtitleText: 'Hmm. Bagus, kamu! Lanjut.', tone: Tone.praise, profile: yuuka, model: info, lang: 'ja')!;
      expect(req.lang, 'ja');
      expect(req.pieces, ['ふむ。', 'いいですね、先生！'], reason: 'closer has no Japanese → not spoken; address in Japanese');

      engine.calls = 0;
      final f = await svc.speakRequest(yuuka, req);
      expect(f, isNotNull);
      expect(engine.calls, 2, reason: 'one synthesis per piece');
      expect(engine.langs.sublist(engine.langs.length - 2), ['ja', 'ja']);
      final bytes = f!.readAsBytesSync();
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');

      // Same line with a different opener: the shared piece comes from cache.
      engine.calls = 0;
      final req2 = SpeechRequest(pieces: ['うへ～', 'いいですね、先生！'], lang: 'ja', tone: Tone.praise);
      await svc.speakRequest(yuuka, req2);
      expect(engine.calls, 1);
      engine.calls = 0;
      await svc.speakRequest(yuuka, req2);
      expect(engine.calls, 0, reason: 'whole combination cached');
    });

    test('falls back to the subtitle language when a line has no Japanese; VITS never speaks Japanese', () async {
      final engine = _SineEngine();
      final svc = CharacterVoiceService(engine: engine, models: store, cacheRoot: () async => tmp);
      final vits = await svc.installModel(write('m.tar.bz2', modelArchive()));
      const line = DialogueLine(
          id: 'x', context: 'income', tier: AffectionTier.neutral, text: 'Bagus.', tone: Tone.praise, expression: 'happy');
      final req = speechRequestFor(
          composed: const ComposedLine(line), subtitleText: 'Bagus.', tone: Tone.praise, profile: profile('a', 260), model: vits, lang: 'ja')!;
      expect(req.lang, 'id');
      expect(req.pieces, ['Bagus.']);
      expect(await svc.speakRequest(profile('a', 260), const SpeechRequest(pieces: ['こんにちは'], lang: 'ja')), isNull);
    });
  });

  group('bundled voice model (shipped in the app)', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    BundledVoice bundledVoice({Map<String, List<int>>? assets}) {
      final meta = {
        'id': 'supertonic-3',
        'files': ['duration_predictor.int8.onnx', 'text_encoder.int8.onnx', 'vector_estimator.int8.onnx',
          'vocoder.int8.onnx', 'tts.json', 'unicode_indexer.bin', 'voice.bin'],
        'num_speakers': 10,
        'speaker_female': [for (var i = 0; i < 10; i++) i < 5],
        'speaker_hz': [193, 215, 168, 199, 168, 142, 97, 111, 124, 88],
      };
      final files = assets ??
          {
            'a/bundle.json': utf8.encode(jsonEncode(meta)),
            for (final f in meta['files'] as List) 'a/$f': [1, 2, 3],
          };
      return BundledVoice(
        assetDir: 'a',
        loadAsset: (name) async => files[name] ?? (throw StateError('no asset $name')),
        service: CharacterVoiceService(engine: _SineEngine(), models: store, cacheRoot: () async => tmp),
        store: store,
        repository: CharacterRepository(db),
      );
    }

    test('first run installs it with calibration from metadata and defaults to Japanese TTS', () async {
      final b = bundledVoice();
      final info = await b.ensureInstalled();
      expect(info, isNotNull);
      expect(info!.isBundled, isTrue);
      expect(info.isSupertonic, isTrue);
      expect(info.speakerFemale, [for (var i = 0; i < 10; i++) i < 5]);
      expect((await store.active())!.isBundled, isTrue);
      final s = await CharacterRepository(db).settings();
      expect(s.voiceMode, VoiceMode.tts);
      expect(s.speechLanguage, 'ja');
      expect(await b.ensureInstalled(), isNull, reason: 'already installed: no-op');
    });

    test('an explicit user choice is respected; a removed bundled model is not reinstalled', () async {
      final repo = CharacterRepository(db);
      // Saving an unrelated setting (old versions wrote voice_mode=babble
      // with it) must not lock the voice to babble.
      await repo.saveSettings(const CharacterSettings(voiceMode: VoiceMode.babble, artStyle: ArtStyle.chibi));
      expect((await repo.settings()).voiceMode, VoiceMode.tts);
      await repo.saveSettings(const CharacterSettings(voiceMode: VoiceMode.babble, speechLanguage: 'id', voiceChosen: true));
      final b = bundledVoice();
      await b.ensureInstalled();
      expect((await repo.settings()).voiceMode, VoiceMode.babble);
      expect((await repo.settings()).speechLanguage, 'id');

      await store.remove();
      await repo.setBundledVoiceDeclined(true);
      expect(await b.ensureInstalled(), isNull);
      expect(await store.active(), isNull);

      // "Kembali ke model bawaan" brings it back and clears the flag.
      expect(await b.install(), isNotNull);
      expect(await repo.bundledVoiceDeclined(), isFalse);
    });

    test('builds without the bundled model simply have none', () async {
      final b = bundledVoice(assets: const {});
      expect(await b.available(), isFalse);
      expect(await b.ensureInstalled(), isNull);
    });
  });

  // Real sherpa-onnx synthesis. Runs only when a model archive is given:
  //   AEGIS_TTS_MODEL=path/to/vits-piper-id_ID-news_tts-medium.tar.bz2
  final real = Platform.environment['AEGIS_TTS_MODEL'];
  test('real offline TTS: Indonesian model, distinct character voices, speed', () async {
    final libDir = p.join(Platform.environment['LOCALAPPDATA'] ?? '', 'Pub', 'Cache', 'hosted', 'pub.dev',
        'sherpa_onnx_windows-1.13.8', 'windows');
    final engine = SherpaTtsEngine(nativeLibDir: libDir);
    addTearDown(engine.dispose);
    final svc = CharacterVoiceService(engine: engine, models: store, cacheRoot: () async => tmp);
    final sw = Stopwatch()..start();
    final info = await svc.installModel(File(real!));
    // ignore: avoid_print
    print('install+calibrate: ${sw.elapsedMilliseconds} ms, baseHz=${info.baseHz?.round()}');
    expect(info.baseHz, isNotNull);

    final out = <String, File>{};
    for (final (id, hz) in [('kiana', 310.0), ('rapi', 250.0), ('andersen', 115.0)]) {
      sw.reset();
      final f = await svc.speak(profile(id, hz), 'Pemasukan diterima. Ayo kita sisihkan untuk tabungan, ya.');
      // ignore: avoid_print
      print('$id: ${sw.elapsedMilliseconds} ms → ${f?.lengthSync()} bytes');
      expect(f, isNotNull);
      out[id] = f!;
    }
    final copy = Directory(Platform.environment['AEGIS_TTS_OUT'] ?? tmp.path);
    for (final e in out.entries) {
      e.value.copySync(p.join(copy.path, 'sample_${e.key}.wav'));
    }
    sw.reset();
    await svc.speak(profile('kiana', 310), 'Pemasukan diterima. Ayo kita sisihkan untuk tabungan, ya.');
    expect(sw.elapsedMilliseconds, lessThan(200), reason: 'cache hit');
  }, skip: real == null ? 'set AEGIS_TTS_MODEL to run' : false, timeout: const Timeout(Duration(minutes: 5)));

  //   AEGIS_TTS_ST_MODEL=path/to/sherpa-onnx-supertonic-3-tts-int8-2026-05-11.tar.bz2
  final st = Platform.environment['AEGIS_TTS_ST_MODEL'];
  test('real Supertonic: Japanese voices for Indonesian subtitles', () async {
    final libDir = p.join(Platform.environment['LOCALAPPDATA'] ?? '', 'Pub', 'Cache', 'hosted', 'pub.dev',
        'sherpa_onnx_windows-1.13.8', 'windows');
    final engine = SherpaTtsEngine(nativeLibDir: libDir);
    addTearDown(engine.dispose);
    final svc = CharacterVoiceService(engine: engine, models: store, cacheRoot: () async => tmp);
    final sw = Stopwatch()..start();
    final info = await svc.installModel(File(st!));
    // ignore: avoid_print
    print('install+calibrate: ${sw.elapsedMilliseconds} ms, speakers=${info.numSpeakers} '
        'hz=${info.speakerHz?.map((h) => h.round()).toList()} peakRSS=${ProcessInfo.maxRss ~/ (1024 * 1024)} MB');
    expect(info.numSpeakers, 10);
    final out = Directory(Platform.environment['AEGIS_TTS_OUT'] ?? tmp.path);
    for (final (id, hz, g, ja) in [
      ('yuuka', 300.0, CharacterGender.female, 'いいですね、先生！なくなる前に、一部を貯金に回してくださいね。'),
      ('kiana', 310.0, CharacterGender.female, 'やった、入金！艦長、貯金しよ……おやつを一個だけ食べてから？'),
      ('andersen', 115.0, CharacterGender.male, '補給が増えたな。一部を予備資金に回しておけ。'),
      ('marian', 245.0, CharacterGender.female, '入金ね！未来のために少し取っておきましょう、指揮官。'),
    ]) {
      sw.reset();
      final f = await svc.speakRequest(profile(id, hz, gender: g), SpeechRequest(pieces: [ja], lang: 'ja', tone: Tone.praise));
      // ignore: avoid_print
      print('$id (sid ${CharacterVoiceService.speakerFor(profile(id, hz, gender: g), info)}): ${sw.elapsedMilliseconds} ms');
      expect(f, isNotNull);
      f!.copySync(p.join(out.path, 'ja_$id.wav'));
    }
  }, skip: st == null ? 'set AEGIS_TTS_ST_MODEL to run' : false, timeout: const Timeout(Duration(minutes: 10)));
}
