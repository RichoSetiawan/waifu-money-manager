import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:path/path.dart' as p;

import '../../../platform/tts/tts_engine.dart';
import '../../../platform/tts/tts_model_store.dart';
import '../../../platform/tts/voice_dsp.dart';
import '../domain/character_models.dart';
import '../domain/reaction_engine.dart';

/// User fine-tuning of one character's TTS voice (multipliers).
class VoiceOverride {
  const VoiceOverride({this.pitch = 1, this.speed = 1, this.speakerId});
  final double pitch;
  final double speed;
  final int? speakerId;

  Map<String, Object?> toJson() => {'pitch': pitch, 'speed': speed, 'sid': ?speakerId};

  static VoiceOverride fromJson(Map<String, Object?> j) => VoiceOverride(
        pitch: ((j['pitch'] as num?) ?? 1).toDouble().clamp(0.75, 1.35).toDouble(),
        speed: ((j['speed'] as num?) ?? 1).toDouble().clamp(0.7, 1.4).toDouble(),
        speakerId: (j['sid'] as num?)?.toInt(),
      );
}

/// What to say: subtitle pieces (default language) and, optionally, the
/// spoken pieces in another language.
class SpeechRequest {
  const SpeechRequest({required this.pieces, required this.lang, this.tone});
  final List<String> pieces;
  final String lang;
  final Tone? tone;

  /// The speech for a composed line in [lang]: the line's own translation
  /// when it has one, otherwise null (caller decides the fallback).
  static SpeechRequest? forComposed(ComposedLine c, CharacterProfile profile, String lang, {required String subtitleLang}) {
    final raw = lang == subtitleLang
        ? [?c.open?.text, c.line.text, ?c.close?.text]
        : c.speechPieces(lang);
    if (raw == null) return null;
    final pieces = [
      for (final piece in raw)
        if (VoiceDsp.speakable(
                lang == subtitleLang
                    ? ReactionEngine.render(piece, profile)
                    : ReactionEngine.renderSpeech(piece, profile, lang),
                lang: lang)
            case final s when s.isNotEmpty)
          s,
    ];
    return pieces.isEmpty ? null : SpeechRequest(pieces: pieces, lang: lang, tone: c.line.tone);
  }
}

/// Chooses what to speak: the line in [lang] when the pack has it and the
/// model speaks it (e.g. Japanese voice, Indonesian subtitle), otherwise
/// the subtitle text itself, otherwise nothing (babble fallback).
SpeechRequest? speechRequestFor({
  required ComposedLine? composed,
  required String subtitleText,
  required Tone tone,
  required CharacterProfile profile,
  required TtsModelInfo model,
  required String lang,
  String subtitleLang = 'id',
}) {
  if (lang != subtitleLang && composed != null && model.speaks(lang)) {
    final r = SpeechRequest.forComposed(composed, profile, lang, subtitleLang: subtitleLang);
    if (r != null) return r;
  }
  if (!model.speaks(subtitleLang)) return null;
  if (composed != null) return SpeechRequest.forComposed(composed, profile, subtitleLang, subtitleLang: subtitleLang);
  final s = VoiceDsp.speakable(subtitleText);
  return s.isEmpty ? null : SpeechRequest(pieces: [s], lang: subtitleLang, tone: tone);
}

/// Turns offline TTS models into distinct character voices and caches the
/// rendered audio (Milestone 6, TDD §9).
///
/// - Multi-speaker models (Supertonic: 5 female + 5 male voices): the
///   character's hand-picked Supertonic voice when the pack has one,
///   otherwise a speaker of matching gender spread over the roster by
///   pitch, plus a small pitch/tempo adjustment.
/// - Single-speaker models (Piper): pitch/tempo/timbre reshaping.
/// - Audio is cached per piece (opener / line / closer) so the finite set
///   of pieces warms up quickly; combinations are concatenated.
///
/// Every failure returns null so the caller can fall back to babble clips
/// or text only — voice never blocks a reaction.
class CharacterVoiceService {
  CharacterVoiceService({
    required TtsEngine engine,
    required TtsModelStore models,
    required Future<Directory> Function() cacheRoot,
    this.maxCacheBytes = 60 * 1024 * 1024,
    this.steps = 5,
  })  : _engine = engine,
        _models = models,
        _cacheRoot = cacheRoot;

  final TtsEngine _engine;
  final TtsModelStore _models;
  final Future<Directory> Function() _cacheRoot;
  final int maxCacheBytes;

  /// Quality/speed trade-off for diffusion models (Supertonic).
  final int steps;
  var _writesSincePrune = 0;

  static const calibrationText = {
    'id': 'Halo, ini suara percobaan untuk mencatat keuangan harian.',
    'ja': 'こんにちは、これは家計簿のテスト音声です。',
    'en': 'Hello, this is a short voice test for the budget app.',
  };
  static const _defaultBaseHz = 220.0;

  /// Pitch above which a measured voice counts as female-range.
  static const femaleHz = 165.0;

  /// Speaker for [profile] on a multi-speaker [model] (null if the model
  /// has one voice or was not calibrated).
  static int? speakerFor(CharacterProfile profile, TtsModelInfo model,
          {VoiceOverride? override, List<CharacterProfile> roster = const []}) =>
      _assign(profile, model, override: override, roster: roster).$1;

  /// Speaker and, when the roster decided it, the pitch factor to use.
  static (int?, double?) _assign(CharacterProfile profile, TtsModelInfo model,
      {VoiceOverride? override, List<CharacterProfile> roster = const []}) {
    if (model.numSpeakers <= 1) return (null, null);
    if (override?.speakerId != null) return (override!.speakerId!.clamp(0, model.numSpeakers - 1), null);
    final hint = profile.voice.supertonic;
    if (hint != null && model.isSupertonic && hint.sid < model.numSpeakers) return (hint.sid, hint.pitch);
    final hz = model.speakerHz;
    if (hz == null || hz.length != model.numSpeakers) {
      return (ReactionEngine.fnv1a(profile.key) % model.numSpeakers, null);
    }
    final wantFemale = switch (profile.gender) {
      CharacterGender.female => true,
      CharacterGender.male => false,
      CharacterGender.other => profile.voice.basePitchHz >= femaleHz,
    };
    bool isFemale(int i) => model.speakerFemale != null && i < model.speakerFemale!.length
        ? model.speakerFemale![i]
        : hz[i] >= femaleHz;
    var candidates = [
      for (var i = 0; i < hz.length; i++)
        if (isFemale(i) == wantFemale) i,
    ];
    if (candidates.isEmpty) candidates = [for (var i = 0; i < hz.length; i++) i];
    candidates.sort((a, b) => hz[a].compareTo(hz[b]));
    // With the active roster known: spread same-gender characters evenly
    // over the speakers by pitch rank (lowest character → lowest voice).
    bool sameGroup(CharacterProfile o) => switch (o.gender) {
          CharacterGender.female => wantFemale,
          CharacterGender.male => !wantFemale,
          CharacterGender.other => (o.voice.basePitchHz >= femaleHz) == wantFemale,
        };
    final group = [for (final o in roster) if (sameGroup(o)) o];
    if (group.any((o) => o.key == profile.key)) {
      // One slot per distinct voice setting: characters configured with the
      // same pitch/speed/brightness share a speaker (and sound the same).
      String sig(CharacterProfile o) => '${o.voice.basePitchHz}/${o.voice.speed}/${o.voice.brightness}';
      final slots = <String, CharacterProfile>{};
      for (final o in group..sort((a, b) => a.key.compareTo(b.key))) {
        slots.putIfAbsent(sig(o), () => o);
      }
      final order = slots.entries.toList()
        ..sort((a, b) {
          final c = a.value.voice.basePitchHz.compareTo(b.value.voice.basePitchHz);
          return c != 0 ? c : a.value.key.compareTo(b.value.key);
        });
      final rank = order.indexWhere((e) => e.key == sig(profile));
      // Centre of the slot's bin, so a lone character (e.g. the only male)
      // gets a mid-range voice rather than the deepest one.
      int binOf(int r) => candidates[((2 * r + 1) * candidates.length) ~/ (2 * order.length)];
      if (!wantFemale || candidates.length < 3) return (binOf(rank), null);
      return _femaleSlot(rank, [for (final e in order) e.value], binOf, candidates, hz);
    }
    // Rank mapping: the character's place in the typical pitch range of
    // its gender picks a speaker of matching rank. Rounding is randomised
    // per character (stable hash) so characters spread over the speakers
    // instead of all taking the highest/lowest one.
    final (lo, hi) = wantFemale ? (230.0, 320.0) : (100.0, 170.0);
    final rel = ((profile.voice.basePitchHz - lo) / (hi - lo)).clamp(0.0, 1.0);
    final jitter = (ReactionEngine.fnv1a(profile.key) % 1000) / 1000 - 0.5;
    final idx = (rel * (candidates.length - 1) + jitter).round().clamp(0, candidates.length - 1);
    return (candidates[idx], null);
  }

  /// Female voices are never deeper than the median female speaker of the
  /// model (Supertonic: 193 Hz, Topaz's voice). Slots whose speaker is
  /// below it move to the upper speakers, as deep as that floor allows
  /// while keeping clear of the voices the other characters already have
  /// (different speaker or ≥ ~4 % pitch apart). Slots already at or above
  /// the floor keep their speaker and pitch.
  static (int, double) _femaleSlot(
    int rank,
    List<CharacterProfile> slots,
    int Function(int rank) binOf,
    List<int> candidates,
    List<double> hz,
  ) {
    double baseFactor(CharacterProfile o) => (o.voice.basePitchHz / _centreHz[true]!).clamp(0.88, 1.12).toDouble();
    final floorHz = hz[candidates[candidates.length ~/ 2]];
    final upper = [for (final c in candidates) if (hz[c] >= floorHz) c];
    // Pass 1: slots that keep their voice.
    final placed = <int, (int, double)>{};
    for (var r = 0; r < slots.length; r++) {
      final sid = binOf(r);
      if (hz[sid] >= floorHz) placed[r] = (sid, baseFactor(slots[r]));
    }
    // Pass 2: too-deep slots, lowest first.
    double distance((int, double) a, (int, double) b) =>
        (math.log(hz[a.$1] * a.$2 / (hz[b.$1] * b.$2)) / math.ln2).abs() + (a.$1 == b.$1 ? 0 : 0.08);
    for (var r = 0; r < slots.length; r++) {
      if (placed.containsKey(r)) continue;
      (int, double)? best;
      var bestScore = double.negativeInfinity;
      (int, double)? lowestClear;
      for (final sid in upper) {
        for (var f = math.max(floorHz / hz[sid], 0.88); f <= 1.12 + 1e-9; f += 0.01) {
          final v = (sid, f);
          final d = placed.isEmpty ? 1.0 : placed.values.map((o) => distance(v, o)).reduce(math.min);
          if (d >= 0.06 && (lowestClear == null || hz[sid] * f < hz[lowestClear.$1] * lowestClear.$2)) {
            lowestClear = v;
          }
          if (d > bestScore) {
            bestScore = d;
            best = v;
          }
        }
      }
      placed[r] = lowestClear ?? best!;
    }
    return placed[rank]!;
  }

  /// Typical speaking pitch of the roster per gender (fine-tuning centre).
  static const _centreHz = {true: 278.0, false: 115.0};

  /// Character profile (+ user override, + line tone) → voice parameters.
  static VoiceParams paramsFor(CharacterProfile profile, TtsModelInfo model,
      {VoiceOverride? override, Tone? tone, List<CharacterProfile> roster = const []}) {
    final (sid, planned) = _assign(profile, model, override: override, roster: roster);
    double pitch;
    if (sid != null && planned != null) {
      pitch = planned;
    } else if (sid != null && model.speakerHz != null) {
      // A real voice of the right gender: only fine-tune around the
      // roster's typical pitch (±12 %), so the voice stays natural.
      final female = model.speakerFemale != null && sid < model.speakerFemale!.length
          ? model.speakerFemale![sid]
          : model.speakerHz![sid] >= femaleHz;
      pitch = (profile.voice.basePitchHz / _centreHz[female]!).clamp(0.88, 1.12).toDouble();
    } else {
      final base = model.baseHz ?? _defaultBaseHz;
      final ratio = profile.voice.basePitchHz / base;
      // One base voice for everyone: male characters are compressed into
      // 0.62–0.85 so they stay intelligible.
      pitch = ratio >= 0.85 ? ratio : 0.62 + ((ratio - 0.45).clamp(0, 0.4) / 0.4) * 0.23;
    }
    var speed = profile.voice.speed;
    if (tone != null) {
      final (tp, ts) = toneProsody(tone.name);
      pitch *= tp;
      speed *= ts;
    }
    if (override != null) {
      pitch *= override.pitch;
      speed *= override.speed;
    }
    return VoiceParams(pitch: pitch, speed: speed, brightness: profile.voice.brightness, speakerId: sid ?? 0)
        .normalized();
  }

  Future<TtsModelInfo?> activeModel() => _models.active();

  /// Installs a model and measures its voice(s): the median pitch of a
  /// single-speaker model, or of every speaker of a multi-speaker one.
  Future<TtsModelInfo> installModel(File archive) async {
    var info = await _models.install(archive);
    await clearCache();
    try {
      final speakers = await _engine.numSpeakers(info);
      info = info.copyWith(numSpeakers: speakers < 1 ? 1 : speakers);
      final lang = info.speaks('id') ? 'id' : (info.spokenLanguages.firstOrNull ?? 'en');
      final text = calibrationText[lang] ?? calibrationText['en']!;
      Future<double?> measure(int sid) async {
        final a = await _engine.synthesize(info, text, speakerId: sid, lang: info.isSupertonic ? lang : null, steps: steps);
        return _pitchOf(a.samples, a.sampleRate);
      }

      if (info.numSpeakers > 1 && info.numSpeakers <= 32) {
        final hz = <double>[];
        for (var sid = 0; sid < info.numSpeakers; sid++) {
          hz.add(await measure(sid) ?? _defaultBaseHz);
        }
        info = info.copyWith(
          speakerHz: hz,
          baseHz: hz.reduce((a, b) => a + b) / hz.length,
          // Supertonic 3 voice styles: F1–F5 (0–4), then M1–M5 (5–9).
          speakerFemale: info.isSupertonic && info.numSpeakers == 10
              ? [for (var i = 0; i < 10; i++) i < 5]
              : [for (final h in hz) h >= femaleHz],
        );
      } else {
        final hz = await measure(0);
        if (hz != null) info = info.copyWith(baseHz: hz);
      }
      await _models.saveCalibration(info);
      return info;
    } catch (_) {
      // Files installed but the model doesn't run: remove them.
      await _engine.dispose();
      await _models.remove();
      throw const TtsModelFailure('Model terpasang tetapi gagal menghasilkan suara. Model dihapus kembali.');
    }
  }

  Future<void> removeModel() async {
    await _engine.dispose();
    await _models.remove();
    await clearCache();
  }

  /// Simple form: speak [text] in the model's default/subtitle language.
  Future<File?> speak(CharacterProfile profile, String text, {Tone? tone, VoiceOverride? override, String lang = 'id'}) {
    final s = VoiceDsp.speakable(text, lang: lang);
    if (s.isEmpty) return Future.value(null);
    return speakRequest(profile, SpeechRequest(pieces: [s], lang: lang, tone: tone), override: override);
  }

  /// Rendered WAV for [req] in [profile]'s voice, cached per piece.
  Future<File?> speakRequest(CharacterProfile profile, SpeechRequest req,
      {VoiceOverride? override, List<CharacterProfile> roster = const []}) async {
    try {
      final model = await _models.active();
      if (model == null || req.pieces.isEmpty) return null;
      if (!model.speaks(req.lang)) return null;
      final params = paramsFor(profile, model, override: override, tone: req.tone, roster: roster);
      final dir = await _cacheDir();
      String key(String text) => crypto.sha1
          .convert(utf8.encode('${model.id}|${model.baseHz}|${params.cacheKey}|${req.lang}|$steps|$text'))
          .toString();

      final whole = File(p.join(dir.path, '${key(req.pieces.join('␞'))}.wav'));
      if (await whole.exists()) {
        await _touch(whole);
        return whole;
      }
      final pieces = <Uint8List>[];
      for (final text in req.pieces) {
        final f = File(p.join(dir.path, '${key(text)}.wav'));
        if (await f.exists()) {
          await _touch(f);
          pieces.add(await f.readAsBytes());
          continue;
        }
        final audio = await _engine.synthesize(model, text,
            speakerId: params.speakerId,
            speed: params.engineSpeed,
            lang: model.isSupertonic ? req.lang : null,
            steps: steps);
        final wav = await _render(audio.samples, audio.sampleRate, params);
        await _write(f, wav);
        pieces.add(wav);
      }
      if (pieces.length == 1) return File(p.join(dir.path, '${key(req.pieces.single)}.wav'));
      final joined = await _concat(pieces);
      await _write(whole, joined);
      return whole;
    } catch (_) {
      return null;
    }
  }

  // Isolate work goes through static helpers so the closure captures only
  // its arguments (a closure inside an async method may capture the
  // method's context, including unsendable futures).
  static Future<double?> _pitchOf(Float32List s, int rate) => Isolate.run(() => VoiceDsp.estimatePitchHz(s, rate));

  static Future<Uint8List> _render(Float32List s, int rate, VoiceParams p) =>
      Isolate.run(() => VoiceDsp.render(s, rate, p));

  static Future<Uint8List> _concat(List<Uint8List> pieces) =>
      Isolate.run(() => VoiceDsp.concatWav(pieces, gapMs: 140));

  Future<void> _write(File f, Uint8List bytes) async {
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(f.path);
    if (++_writesSincePrune >= 10) {
      _writesSincePrune = 0;
      await pruneCache();
    }
  }

  static Future<void> _touch(File f) async {
    try {
      await f.setLastModified(DateTime.now()); // LRU
    } catch (_) {}
  }

  Future<Directory> _cacheDir() async {
    final d = Directory(p.join((await _cacheRoot()).path, 'tts_cache'));
    await d.create(recursive: true);
    return d;
  }

  /// Deletes least-recently-used clips above [maxCacheBytes].
  Future<int> pruneCache() async {
    final dir = await _cacheDir();
    final files = <(File, int, DateTime)>[];
    var total = 0;
    await for (final e in dir.list(followLinks: false)) {
      if (e is! File) continue;
      final st = await e.stat();
      files.add((e, st.size, st.modified));
      total += st.size;
    }
    if (total <= maxCacheBytes) return 0;
    files.sort((a, b) => a.$3.compareTo(b.$3));
    var removed = 0;
    for (final (f, size, _) in files) {
      if (total <= maxCacheBytes * 0.8) break;
      try {
        await f.delete();
        total -= size;
        removed++;
      } catch (_) {}
    }
    return removed;
  }

  Future<void> clearCache() async {
    final d = Directory(p.join((await _cacheRoot()).path, 'tts_cache'));
    try {
      if (await d.exists()) await d.delete(recursive: true);
    } catch (_) {}
  }

  Future<void> dispose() => _engine.dispose();
}
