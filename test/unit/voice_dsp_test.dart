import 'dart:math' as math;
import 'dart:typed_data';

import 'package:aegis_ledger/features/characters/application/character_voice.dart';
import 'package:aegis_ledger/features/characters/domain/character_models.dart';
import 'package:aegis_ledger/platform/tts/tts_model_store.dart';
import 'package:aegis_ledger/platform/tts/voice_dsp.dart';
import 'package:flutter_test/flutter_test.dart';

Float32List sine(double hz, {int rate = 22050, double seconds = 1}) {
  final n = (rate * seconds).round();
  return Float32List.fromList([for (var i = 0; i < n; i++) 0.5 * math.sin(2 * math.pi * hz * i / rate)]);
}

CharacterProfile profile(String id, double hz, double speed, double brightness,
        {CharacterGender gender = CharacterGender.female, ({int sid, double pitch})? supertonic}) =>
    CharacterProfile(
      packId: 'p',
      id: id,
      displayName: id,
      franchise: 'f',
      gender: gender,
      traits: const [],
      supportedTiers: const [AffectionTier.neutral],
      addressAs: 'kamu',
      themeColor: 0,
      accentColor: 0,
      voice: VoiceProfile(basePitchHz: hz, speed: speed, brightness: brightness, supertonic: supertonic),
    );

const model = TtsModelInfo(id: 'm', dir: '/m', modelFile: '/m/m.onnx', tokensFile: '/m/tokens.txt', baseHz: 260);

void main() {
  test('pitch estimation finds a sine frequency', () {
    expect(VoiceDsp.estimatePitchHz(sine(220), 22050), closeTo(220, 6));
    expect(VoiceDsp.estimatePitchHz(Float32List(22050), 22050), isNull);
  });

  test('resampling shifts pitch and shortens/lengthens accordingly', () {
    final up = VoiceDsp.resample(sine(200), 1.25);
    expect(up.length, closeTo(22050 / 1.25, 1));
    expect(VoiceDsp.estimatePitchHz(up, 22050), closeTo(250, 8));
    final down = VoiceDsp.resample(sine(200), 0.7);
    expect(VoiceDsp.estimatePitchHz(down, 22050), closeTo(140, 6));
    // Engine speed compensates so the final tempo equals the target.
    const p = VoiceParams(pitch: 1.25, speed: 1.0, brightness: 0.5);
    expect(p.engineSpeed * p.pitch, closeTo(1.0, 1e-9));
  });

  test('wav encoding and normalisation', () {
    final s = Float32List.fromList([0, 2, -4]);
    VoiceDsp.normalize(s);
    expect(s.map((v) => v.abs()).reduce(math.max), closeTo(0.89, 1e-6));
    final wav = VoiceDsp.wav(s, 22050);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(ByteData.sublistView(wav).getUint32(24, Endian.little), 22050);
    expect(wav.length, 44 + 6);
  });

  test('WAV concatenation keeps every sample and inserts silence', () {
    final a = VoiceDsp.wav(Float32List.fromList([0.5, -0.5, 0.25]), 1000);
    final b = VoiceDsp.wav(Float32List.fromList([0.1]), 1000);
    final joined = VoiceDsp.concatWav([a, b], gapMs: 2);
    final d = ByteData.sublistView(joined);
    expect(d.getUint32(40, Endian.little), (3 + 2 + 1) * 2);
    expect(joined.length, 44 + 12);
    expect(d.getInt16(44 + 2 * 2, Endian.little), (0.25 * 32767).round(), reason: 'last sample of the first piece');
    expect(d.getInt16(44 + 3 * 2, Endian.little), 0, reason: 'gap');
    expect(d.getInt16(44 + 5 * 2, Endian.little), (0.1 * 32767).round());
  });

  test('speakable text drops stage directions and symbols', () {
    expect(VoiceDsp.speakable('Hmm... *menguap* Uhee~ santai saja~'), 'Hmm, Uhee santai saja');
    expect(VoiceDsp.speakable('...!'), '!');
    expect(VoiceDsp.speakable('おごってくれる？……じゃなくて、まず貯金だね。', lang: 'ja'), 'おごってくれる？じゃなくて、まず貯金だね。');
    expect(VoiceDsp.speakable('……おい。', lang: 'ja'), 'おい。');
    expect(VoiceDsp.speakable('お祝いしよ……貯金でね。', lang: 'ja'), 'お祝いしよ、貯金でね。');
  });

  test('each fan-pack voice profile maps to distinct, bounded TTS parameters', () {
    // Values from tool/fan_pack/roster.dart (pitch Hz, speed, brightness).
    final roster = {
      'yuuka': (300.0, 1.1, 0.6), 'hoshino': (270.0, 0.85, 0.4), 'rapi': (250.0, 1.0, 0.5),
      'anis': (290.0, 1.15, 0.7), 'topaz': (280.0, 1.05, 0.65), 'andersen': (115.0, 0.9, 0.4),
      'maria': (245.0, 0.95, 0.55), 'marian': (245.0, 0.95, 0.55), 'kiana': (310.0, 1.2, 0.75), 'wakamo': (255.0, 0.95, 0.5),
    };
    final params = {
      for (final e in roster.entries)
        e.key: CharacterVoiceService.paramsFor(profile(e.key, e.value.$1, e.value.$2, e.value.$3), model),
    };
    // Dr. Maria deliberately shares Marian: Queen's voice; everyone else differs.
    expect(params.values.map((p) => p.cacheKey).toSet().length, roster.length - 1);
    expect(params['maria'], params['marian']);
    for (final p in params.values) {
      expect(p.pitch, inInclusiveRange(VoiceParams.minPitch, VoiceParams.maxPitch));
    }
    expect(params['kiana']!.pitch, greaterThan(params['rapi']!.pitch));
    expect(params['andersen']!.pitch, lessThan(params['marian']!.pitch));
    expect(params['andersen']!.pitch, lessThan(0.75));

    final tuned = CharacterVoiceService.paramsFor(profile('rapi', 250, 1, 0.5), model,
        override: const VoiceOverride(pitch: 1.2, speed: 0.8), tone: Tone.praise);
    expect(tuned.pitch, greaterThan(params['rapi']!.pitch));
    expect(tuned.speed, lessThan(params['rapi']!.speed));
  });

  test('bundled Supertonic: no female voice deeper than Topaz; the others keep theirs', () {
    // Calibration shipped in assets/tts/supertonic-3/bundle.json.
    const st = TtsModelInfo(
      id: 'st', dir: '/st', modelFile: '/st/m', tokensFile: '/st/t', kind: 'supertonic', numSpeakers: 10, //
      speakerHz: [193, 215, 168, 199, 168, 142, 97, 111, 124, 88],
      speakerFemale: [true, true, true, true, true, false, false, false, false, false],
    );
    final cast = {
      'yuuka': (300.0, 1.1, 0.6), 'hoshino': (270.0, 0.85, 0.4), 'wakamo': (255.0, 0.95, 0.5),
      'rapi': (250.0, 1.0, 0.5), 'anis': (290.0, 1.15, 0.7), 'marian': (245.0, 0.95, 0.55),
      'maria': (245.0, 0.95, 0.55), 'topaz': (280.0, 1.05, 0.65), 'kiana': (310.0, 1.2, 0.75),
    };
    final roster = [
      for (final e in cast.entries) profile(e.key, e.value.$1, e.value.$2, e.value.$3),
      profile('andersen', 115, 0.9, 0.4, gender: CharacterGender.male),
    ];
    double hzOf(String id) {
      final p = CharacterVoiceService.paramsFor(roster.firstWhere((r) => r.id == id), st, roster: roster);
      return st.speakerHz![p.speakerId] * p.pitch;
    }

    final topaz = hzOf('topaz');
    expect(topaz, closeTo(194, 1.5), reason: 'Topaz unchanged: the reference');
    for (final id in ['marian', 'maria', 'rapi', 'wakamo']) {
      expect(hzOf(id), greaterThanOrEqualTo(192.5), reason: '$id is no deeper than Topaz');
    }
    expect(hzOf('maria'), hzOf('marian'));
    // Unchanged: Hoshino (was fine), Anis, Yuuka, Kiana.
    expect(hzOf('hoshino'), closeTo(193 * 270 / 278, 0.5));
    expect(hzOf('anis'), closeTo(199 * 290 / 278, 0.5));
    expect(hzOf('yuuka'), closeTo(215 * 300 / 278, 0.5));
    expect(hzOf('kiana'), closeTo(215 * 310 / 278, 0.5));
    // Still told apart: no two characters (other than Maria/Marian) share
    // both speaker and pitch.
    final keys = {
      for (final id in cast.keys.where((k) => k != 'maria'))
        CharacterVoiceService.paramsFor(roster.firstWhere((r) => r.id == id), st, roster: roster).cacheKey,
    };
    expect(keys, hasLength(cast.length - 1));
  });

  test('a hand-picked Supertonic voice from the pack wins, whatever the roster', () {
    const st = TtsModelInfo(
      id: 'st', dir: '/st', modelFile: '/st/m', tokensFile: '/st/t', kind: 'supertonic', numSpeakers: 10, //
      speakerHz: [193, 215, 168, 199, 168, 142, 97, 111, 124, 88],
      speakerFemale: [true, true, true, true, true, false, false, false, false, false],
    );
    final marian = profile('marian', 245, 0.95, 0.55, supertonic: (sid: 0, pitch: 1.06));
    final others = [for (var i = 0; i < 8; i++) profile('c$i', 240.0 + 10 * i, 1, 0.5)];
    final alone = CharacterVoiceService.paramsFor(marian, st, roster: [marian]);
    final crowd = CharacterVoiceService.paramsFor(marian, st, roster: [marian, ...others]);
    expect(alone.speakerId, 0);
    expect(alone.pitch, closeTo(1.06, 1e-9));
    expect(crowd.cacheKey, alone.cacheKey, reason: 'new characters never shift a fixed voice');
    // The user's own fine-tuning still applies on top.
    final tuned = CharacterVoiceService.paramsFor(marian, st, override: const VoiceOverride(pitch: 1.1));
    expect(tuned.pitch, closeTo(1.06 * 1.1, 1e-9));
    expect(CharacterVoiceService.paramsFor(marian, st, override: const VoiceOverride(speakerId: 3)).speakerId, 3);
    // Other models ignore the hint.
    expect(CharacterVoiceService.paramsFor(marian, model).speakerId, 0);
    expect(CharacterVoiceService.paramsFor(marian, model).pitch, isNot(closeTo(1.06, 1e-6)));
  });
}
