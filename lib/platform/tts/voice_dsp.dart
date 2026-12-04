/// Pure-Dart audio helpers for character voices (Milestone 6).
///
/// One base TTS voice is turned into distinct character voices with:
/// - pitch: resampling by `p` (raises/lowers pitch *and* formants);
/// - duration compensation: the TTS is asked to speak `p`× slower first,
///   so after resampling the tempo equals the character's speed;
/// - timbre: a gentle spectral tilt (brightness).
library;

import 'dart:math' as math;
import 'dart:typed_data';

class VoiceParams {
  const VoiceParams({required this.pitch, required this.speed, required this.brightness, this.speakerId = 0});

  /// Pitch factor (1 = model voice). Clamped to a natural-ish range.
  final double pitch;

  /// Tempo factor (1 = model default).
  final double speed;

  /// 0 = darker, 0.5 = neutral, 1 = brighter.
  final double brightness;

  /// For multi-speaker models.
  final int speakerId;

  static const minPitch = 0.62;
  static const maxPitch = 1.35;

  VoiceParams normalized() => VoiceParams(
        pitch: pitch.clamp(minPitch, maxPitch).toDouble(),
        speed: speed.clamp(0.6, 1.6).toDouble(),
        brightness: brightness.clamp(0, 1).toDouble(),
        speakerId: speakerId < 0 ? 0 : speakerId,
      );

  /// Speed to request from the TTS engine so that tempo is [speed] after
  /// resampling by [pitch].
  double get engineSpeed => (speed / pitch).clamp(0.3, 3.0).toDouble();

  String get cacheKey =>
      '${pitch.toStringAsFixed(3)}/${speed.toStringAsFixed(3)}/${brightness.toStringAsFixed(2)}/$speakerId';

  @override
  bool operator ==(Object other) => other is VoiceParams && other.cacheKey == cacheKey;

  @override
  int get hashCode => cacheKey.hashCode;
}

/// Tone of a line → small prosody tweak (pitch, speed multipliers).
(double, double) toneProsody(String tone) => switch (tone) {
      'praise' => (1.04, 1.03),
      'shocked' => (1.08, 1.08),
      'critique' => (0.98, 1.0),
      'advice' => (0.99, 0.95),
      _ => (1.0, 1.0),
    };

abstract final class VoiceDsp {
  /// Resamples so that playback at the same sample rate is [factor]×
  /// higher in pitch and 1/[factor] as long. Windowed-sinc interpolation
  /// with a cutoff that prevents aliasing when shifting up.
  static Float32List resample(Float32List input, double factor) {
    if (input.isEmpty || (factor - 1).abs() < 1e-4) return Float32List.fromList(input);
    final outLen = (input.length / factor).floor();
    final out = Float32List(outLen);
    const taps = 8; // half-width in input samples
    const phases = 512; // fractional-position resolution of the kernel table
    final cutoff = factor > 1 ? 1 / factor : 1.0;
    // Precomputed windowed-sinc kernel: table[phase][tap], tap k covers
    // offset (k - taps + 1) - frac. Avoids trig in the inner loop.
    final table = Float32List((phases + 1) * 2 * taps);
    for (var ph = 0; ph <= phases; ph++) {
      final frac = ph / phases;
      for (var k = 0; k < 2 * taps; k++) {
        final d = frac - (k - taps + 1); // distance pos - sample
        final x = d * cutoff;
        final sinc = x.abs() < 1e-9 ? 1.0 : math.sin(math.pi * x) / (math.pi * x);
        final w = d.abs() >= taps ? 0.0 : 0.5 + 0.5 * math.cos(math.pi * d / taps);
        table[ph * 2 * taps + k] = sinc * w;
      }
    }
    final last = input.length - 1;
    for (var i = 0; i < outLen; i++) {
      final pos = i * factor;
      final center = pos.floor();
      final row = ((pos - center) * phases).round() * 2 * taps;
      var acc = 0.0, norm = 0.0;
      var idx = center - taps + 1;
      for (var k = 0; k < 2 * taps; k++, idx++) {
        if (idx < 0 || idx > last) continue;
        final c = table[row + k];
        acc += input[idx] * c;
        norm += c;
      }
      out[i] = norm == 0 ? 0 : acc / norm;
    }
    return out;
  }

  /// First-order tilt: brightness > 0.5 adds high frequencies, < 0.5 rolls
  /// them off. In place.
  static void tilt(Float32List s, double brightness) {
    final amount = (brightness - 0.5) * 1.2; // -0.6..0.6
    if (amount.abs() < 0.02 || s.isEmpty) return;
    var low = 0.0;
    for (var i = 0; i < s.length; i++) {
      final x = s[i];
      low += 0.25 * (x - low); // one-pole low-pass
      s[i] = x + amount * (x - low); // ± high band
    }
  }

  /// Peak-normalises to [peak] (avoids clipping after tilt). In place.
  static void normalize(Float32List s, {double peak = 0.89}) {
    var max = 0.0;
    for (final v in s) {
      final a = v.abs();
      if (a > max) max = a;
    }
    if (max < 1e-6) return;
    final g = peak / max;
    for (var i = 0; i < s.length; i++) {
      s[i] *= g;
    }
  }

  /// Mono 16-bit PCM WAV.
  static Uint8List wav(Float32List samples, int sampleRate) {
    final data = ByteData(44 + samples.length * 2);
    void str(int o, String v) {
      for (var i = 0; i < v.length; i++) {
        data.setUint8(o + i, v.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    data.setUint32(4, 36 + samples.length * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    data
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, sampleRate, Endian.little)
      ..setUint32(28, sampleRate * 2, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little);
    str(36, 'data');
    data.setUint32(40, samples.length * 2, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      data.setInt16(44 + i * 2, (samples[i] * 32767).round().clamp(-32768, 32767), Endian.little);
    }
    return data.buffer.asUint8List();
  }

  /// Joins mono 16-bit WAVs (same sample rate) with [gapMs] of silence.
  static Uint8List concatWav(List<Uint8List> wavs, {int gapMs = 120}) {
    if (wavs.isEmpty) return wav(Float32List(0), 22050);
    final rate = ByteData.sublistView(wavs.first).getUint32(24, Endian.little);
    final gap = (rate * gapMs / 1000).round();
    var total = 0;
    for (final w in wavs) {
      total += (w.length - 44) ~/ 2;
    }
    total += gap * (wavs.length - 1);
    final out = ByteData(44 + total * 2);
    final header = wav(Float32List(0), rate);
    for (var i = 0; i < 44; i++) {
      out.setUint8(i, header[i]);
    }
    out.setUint32(4, 36 + total * 2, Endian.little);
    out.setUint32(40, total * 2, Endian.little);
    final bytes = out.buffer.asUint8List();
    var o = 44;
    for (var k = 0; k < wavs.length; k++) {
      final pcm = (wavs[k].length - 44) ~/ 2 * 2;
      bytes.setRange(o, o + pcm, wavs[k], 44);
      o += pcm;
      if (k < wavs.length - 1) o += gap * 2; // zeros = silence
    }
    return bytes;
  }

  /// Full post-processing chain applied to raw TTS output.
  static Uint8List render(Float32List raw, int sampleRate, VoiceParams p) {
    final shifted = resample(raw, p.pitch);
    tilt(shifted, p.brightness);
    normalize(shifted);
    return wav(shifted, sampleRate);
  }

  /// Median fundamental frequency of voiced frames, or null if nothing
  /// voiced was found. YIN (de Cheveigné & Kawahara, 2002): cumulative mean
  /// normalised difference with an absolute threshold, which avoids the
  /// octave errors plain autocorrelation makes. Used to calibrate voices.
  static double? estimatePitchHz(Float32List s, int sampleRate) {
    // Work at ~11–16 kHz: plenty for 60–500 Hz and 3–4× cheaper.
    var x = s;
    var rate = sampleRate;
    while (rate > 16000) {
      final half = Float32List(x.length ~/ 2);
      for (var i = 0; i < half.length; i++) {
        half[i] = 0.5 * (x[2 * i] + x[2 * i + 1]);
      }
      x = half;
      rate ~/= 2;
    }
    final frame = (rate * 0.04).round();
    final hop = frame ~/ 2;
    final minLag = (rate / 500).floor();
    final maxLag = (rate / 60).ceil();
    var peak = 0.0;
    for (final v in x) {
      if (v.abs() > peak) peak = v.abs();
    }
    if (peak < 1e-4) return null;
    final d = Float64List(maxLag + 2);
    final pitches = <double>[];
    for (var start = 0; start + frame + maxLag + 1 < x.length; start += hop) {
      var energy = 0.0;
      for (var i = start; i < start + frame; i++) {
        energy += x[i] * x[i];
      }
      if (energy / frame < (peak * peak) * 0.01) continue; // silence
      // Difference function and its cumulative-mean normalisation.
      var running = 0.0;
      var lag = 0;
      for (var tau = 1; tau <= maxLag + 1; tau++) {
        var sum = 0.0;
        for (var i = start; i < start + frame; i++) {
          final diff = x[i] - x[i + tau];
          sum += diff * diff;
        }
        running += sum;
        d[tau] = running == 0 ? 1 : sum * tau / running;
      }
      for (var tau = minLag; tau <= maxLag; tau++) {
        if (d[tau] < 0.15) {
          while (tau + 1 <= maxLag && d[tau + 1] < d[tau]) {
            tau++;
          }
          lag = tau;
          break;
        }
      }
      if (lag == 0) continue; // unvoiced frame
      // Parabolic interpolation for sub-sample precision.
      final a = d[lag - 1], b = d[lag], c = d[lag + 1];
      final denom = a - 2 * b + c;
      final refined = denom.abs() < 1e-12 ? lag.toDouble() : lag + 0.5 * (a - c) / denom;
      pitches.add(rate / refined);
    }
    if (pitches.length < 3) return null;
    pitches.sort();
    return pitches[pitches.length ~/ 2];
  }

  /// Text cleanup for speech: drops stage directions (`*menguap*`),
  /// decorative symbols, and turns ellipses into pauses (`, ` or the
  /// Japanese `、`).
  static String speakable(String text, {String lang = 'id'}) {
    var t = text.replaceAll(RegExp(r'\*[^*]{1,40}\*'), ' ').replaceAll(RegExp(r'[~♪★☆♥❤]+'), '');
    if (lang == 'ja') {
      return t
          .replaceAll(RegExp(r'…+|\.{2,}'), '、')
          .replaceAllMapped(RegExp(r'([、。！？!?])、+'), (m) => m.group(1)!)
          .replaceAll(RegExp(r'^[、\s]+'), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }
    return t
        .replaceAll(RegExp(r'\.{2,}|…'), ', ')
        .replaceAll(RegExp(r'\s*,\s*,'), ',')
        .replaceAll(RegExp(r'^\s*[,.]\s*'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
