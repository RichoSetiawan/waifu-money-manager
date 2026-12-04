import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bootstrap/providers.dart';
import '../../../platform/tts/tts_model_store.dart';
import '../application/character_voice.dart';
import '../domain/character_models.dart';

/// Speaks [r]: TTS when enabled and a model is installed; otherwise (or on
/// any failure) the pack's babble clip. Completes when playback ends.
/// Audio that is ready after [isCurrent] turned false is dropped.
/// [alarm]: speak over the alarm stream (the work alarm scene).
Future<void> speakReaction(WidgetRef ref, Reaction r, {required bool Function() isCurrent, bool alarm = false}) async {
  final player = ref.read(voicePlayerProvider);
  // Await the real settings: right after a cold start nothing may have
  // loaded them yet, and a synchronous read would return the defaults
  // (babble) instead of the user's choice.
  CharacterSettings settings;
  try {
    settings = await ref.read(characterSettingsProvider.future);
  } catch (_) {
    settings = const CharacterSettings();
  }
  if (!isCurrent() || settings.voiceMuted) return;
  String? path;
  // Await: on a fresh start nothing may have loaded the provider yet, and a
  // synchronous `.value` would silently fall back to babble.
  TtsModelInfo? model;
  if (settings.voiceMode == VoiceMode.tts) {
    try {
      model = await ref.read(ttsModelProvider.future);
    } catch (_) {}
  }
  if (!isCurrent()) return;
  if (settings.voiceMode == VoiceMode.tts && model != null) {
    final req = speechRequestFor(
      composed: r.composed,
      subtitleText: r.text,
      tone: r.line.tone,
      profile: r.character.profile,
      model: model,
      lang: settings.speechLanguage,
    );
    if (req != null) {
      final file = await ref.read(characterVoiceServiceProvider).speakRequest(
            r.character.profile,
            req,
            override: ref.read(voiceOverridesProvider).value?[r.character.profile.key],
            roster: [for (final c in ref.read(loadedCharactersProvider).value ?? const <LoadedCharacter>[]) c.profile],
          );
      path = file?.path;
    }
  }
  if (path == null) {
    final reader = ref.read(packReadersProvider)[r.character.profile.packId];
    if (r.clip == null || reader == null) return;
    try {
      path = reader.resolve(r.clip!);
    } catch (_) {
      return;
    }
  }
  if (!isCurrent()) return;
  try {
    await player.stop();
    await player.play(path, volume: settings.volume, alarm: alarm);
  } catch (_) {}
}
