import 'dart:io';

import 'package:audio_session/audio_session.dart'
    show AndroidAudioAttributes, AndroidAudioContentType, AndroidAudioUsage;
import 'package:just_audio/just_audio.dart';

/// Plays short voice clips. Every failure is swallowed: voice is an
/// enhancement and must never break a workflow (TDD §12.4).
abstract interface class VoicePlayer {
  /// [alarm]: play on the alarm stream (Android), as loud as the alarm
  /// itself; otherwise the media stream.
  Future<void> play(String filePath, {required double volume, bool alarm = false});
  Future<void> stop();
  Future<void> dispose();
}

class JustAudioVoicePlayer implements VoicePlayer {
  AudioPlayer? _player; // created lazily: no audio engine until first use
  bool _broken = false;
  bool? _alarmStream;

  @override
  Future<void> play(String filePath, {required double volume, bool alarm = false}) async {
    if (_broken) return;
    try {
      // Our own Android audio attributes (alarm or media stream); the
      // shared audio-session config would otherwise override them.
      final player = _player ??= AudioPlayer(androidApplyAudioAttributes: false);
      await player.stop();
      if (Platform.isAndroid && _alarmStream != alarm) {
        _alarmStream = alarm;
        await player.setAndroidAudioAttributes(AndroidAudioAttributes(
          usage: alarm ? AndroidAudioUsage.alarm : AndroidAudioUsage.media,
          contentType: AndroidAudioContentType.speech,
        ));
      }
      await player.setVolume(volume.clamp(0, 1));
      await player.setFilePath(filePath);
      await player.play();
    } catch (_) {
      // e.g. no audio plugin on this platform (Linux without media_kit) or
      // a corrupt clip → subtitle-only from now on for this session.
      _broken = true;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    try {
      await _player?.dispose();
    } catch (_) {}
    _player = null;
  }
}

class SilentVoicePlayer implements VoicePlayer {
  const SilentVoicePlayer();
  @override
  Future<void> play(String filePath, {required double volume, bool alarm = false}) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}
