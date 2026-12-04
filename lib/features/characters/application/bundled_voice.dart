import 'dart:convert';

import '../../../platform/tts/tts_model_store.dart';
import '../data/character_repository.dart';
import 'character_voice.dart';

/// The voice model shipped inside the app (Supertonic 3, multilingual).
///
/// It is copied from the app assets to app storage once, in the
/// background. Default for a fresh install: TTS voice in Japanese with
/// Indonesian subtitles. If the user removes the bundled model (e.g. to
/// save space) it is not reinstalled automatically; the settings screen
/// offers to bring it back.
class BundledVoice {
  BundledVoice({
    required this.assetDir,
    required Future<List<int>> Function(String asset) loadAsset,
    required CharacterVoiceService service,
    required TtsModelStore store,
    required CharacterRepository repository,
  })  : _load = loadAsset,
        _service = service,
        _store = store,
        _repo = repository;

  final String assetDir;
  final Future<List<int>> Function(String asset) _load;
  final CharacterVoiceService _service;
  final TtsModelStore _store;
  final CharacterRepository _repo;
  Future<TtsModelInfo?>? _running;

  Future<Map<String, Object?>?> _meta() async {
    try {
      return (jsonDecode(utf8.decode(await _load('$assetDir/bundle.json'))) as Map).cast<String, Object?>();
    } catch (_) {
      return null; // not bundled in this build
    }
  }

  Future<bool> available() async => await _meta() != null;

  /// Installs the bundled model unless another model is active or the user
  /// removed it before. Safe to call on every start.
  Future<TtsModelInfo?> ensureInstalled() => _running ??= () async {
        try {
          if (await _store.active() != null) return null;
          if (await _repo.bundledVoiceDeclined()) return null;
          // Japanese voice + Indonesian subtitles is the default as soon as a
          // model exists (CharacterSettings); an explicit choice is kept.
          return await install();
        } finally {
          _running = null;
        }
      }();

  /// (Re)installs the bundled model, replacing the active one.
  Future<TtsModelInfo?> install() async {
    final meta = await _meta();
    if (meta == null) return null;
    final files = [for (final f in (meta['files'] as List)) f as String];
    final info = await _store.installFromAssets(
      files: files,
      load: (name) => _load('$assetDir/$name'),
      meta: meta,
    );
    await _repo.setBundledVoiceDeclined(false);
    await _service.clearCache();
    return info;
  }
}
