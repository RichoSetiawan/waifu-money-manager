import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../platform/tts/tts_model_store.dart';
import '../domain/character_models.dart';

/// Offline TTS voice model management + voice mode (Milestone 6).
class TtsSection extends ConsumerStatefulWidget {
  const TtsSection({super.key});

  @override
  ConsumerState<TtsSection> createState() => _TtsSectionState();
}

class _TtsSectionState extends ConsumerState<TtsSection> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(characterSettingsProvider).asData?.value ?? const CharacterSettings();
    final model = ref.watch(ttsModelProvider).value;
    final bundled = ref.watch(bundledVoiceProvider);
    final repo = ref.read(characterRepositoryProvider);
    final t = Theme.of(context).textTheme;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ListTile(
        leading: const Icon(Icons.graphic_eq),
        title: const Text('Jenis suara'),
        subtitle: Text(model == null
            ? 'TTS butuh model suara offline. Tanpa model, karakter memakai suara babble.'
            : 'TTS membacakan kalimat karakter. Babble memakai klip pendek ala visual novel.'),
        trailing: SegmentedButton<VoiceMode>(
          showSelectedIcon: false,
          segments: [
            const ButtonSegment(value: VoiceMode.babble, label: Text('Babble')),
            ButtonSegment(value: VoiceMode.tts, label: const Text('TTS'), enabled: model != null),
          ],
          selected: {model == null ? VoiceMode.babble : settings.voiceMode},
          onSelectionChanged: (s) => repo.saveSettings(settings.copyWith(voiceMode: s.first, voiceChosen: true)),
        ),
      ),
      if (model != null)
        ListTile(
          leading: const Icon(Icons.translate),
          title: const Text('Bahasa suara'),
          subtitle: const Text('Teks di balon tetap bahasa Indonesia, seperti anime dengan subtitle.'),
          trailing: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: 'id', label: const Text('Indonesia'), enabled: model.speaks('id')),
              ButtonSegment(value: 'ja', label: const Text('Jepang'), enabled: model.speaks('ja') && model.isSupertonic),
            ],
            selected: {settings.speechLanguage == 'ja' && model.speaks('ja') ? 'ja' : 'id'},
            onSelectionChanged: (s) => repo.saveSettings(settings.copyWith(speechLanguage: s.first, voiceChosen: true)),
          ),
        ),
      if (model == null && bundled != null)
        ListTile(
          leading: const Icon(Icons.record_voice_over_outlined),
          title: const Text('Pasang model suara bawaan'),
          subtitle: const Text('Supertonic 3: Indonesia + Jepang, 5 suara wanita & 5 pria (±140 MB, sudah ada di aplikasi).'),
          trailing: _busy ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3)) : null,
          onTap: _busy ? null : _installBundled,
        ),
      if (model == null || !model.isBundled)
        ListTile(
          leading: const Icon(Icons.download_for_offline_outlined),
          title: Text(model == null ? 'Impor model suara (.tar.bz2 / .zip)' : 'Ganti dengan model lain (.tar.bz2 / .zip)'),
          subtitle: const Text('Model sherpa-onnx Supertonic atau Piper/VITS, mis. vits-piper-id_ID-news_tts-medium (±65 MB). '
              'Diproses di perangkat; tidak ikut backup.'),
          trailing: _busy ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3)) : null,
          onTap: _busy ? null : _import,
        ),
      if (model != null && model.isBundled)
        ListTile(
          leading: const Icon(Icons.swap_horiz),
          title: const Text('Ganti dengan model lain (.tar.bz2 / .zip)'),
          subtitle: const Text('Model bawaan bisa dipasang lagi kapan saja.'),
          onTap: _busy ? null : _import,
        ),
      if (model != null && !model.isBundled && bundled != null)
        ListTile(
          leading: const Icon(Icons.restore),
          title: const Text('Kembali ke model bawaan'),
          subtitle: const Text('Supertonic 3 (Indonesia + Jepang).'),
          onTap: _busy ? null : _installBundled,
        ),
      if (model != null)
        ListTile(
          leading: const Icon(Icons.record_voice_over),
          title: Text(model.isBundled ? '${model.id} (bawaan)' : model.id),
          subtitle: Text([
            '${(model.sizeBytes / 1024 / 1024).toStringAsFixed(0)} MB',
            if (model.isSupertonic) '${model.spokenLanguages.length} bahasa' else if (model.language != null) 'bahasa ${model.language}',
            if (model.speakerFemale != null)
              '${model.speakerFemale!.where((f) => f).length} suara wanita, ${model.speakerFemale!.where((f) => !f).length} pria'
            else
              '${model.numSpeakers} suara dasar',
          ].join(' · ')),
          trailing: IconButton(
            tooltip: 'Hapus model',
            icon: const Icon(Icons.delete_outline),
            onPressed: _busy ? null : _remove,
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text(
          'Setiap karakter punya nada, tempo, dan warna suara sendiri yang dibentuk dari suara dasar model. '
          'Atur per karakter di galeri (ketuk karakter di Roster).',
          style: t.bodySmall,
        ),
      ),
    ]);
  }

  Future<void> _installBundled() async {
    final bundled = ref.read(bundledVoiceProvider);
    if (bundled == null) return;
    setState(() => _busy = true);
    try {
      final info = await bundled.install();
      ref.invalidate(ttsModelProvider);
      if (info != null) {
        final settings = ref.read(characterSettingsProvider).asData?.value ?? const CharacterSettings();
        await ref.read(characterRepositoryProvider).saveSettings(settings.copyWith(voiceMode: VoiceMode.tts));
        if (mounted) showInfo(context, 'Model suara bawaan terpasang.');
      }
    } on TtsModelFailure catch (e) {
      if (mounted) showInfo(context, e.message);
    } catch (_) {
      if (mounted) showInfo(context, 'Model bawaan tidak dapat dipasang.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final files = await FilePicker.pickFiles(dialogTitle: 'Pilih model suara sherpa-onnx (.tar.bz2 / .zip)');
    if (files.isEmpty || files.first.path == null || !mounted) return;
    final path = files.first.path!;
    setState(() => _busy = true);
    try {
      final info = await ref.read(characterVoiceServiceProvider).installModel(File(path));
      ref.invalidate(ttsModelProvider);
      final settings = ref.read(characterSettingsProvider).asData?.value ?? const CharacterSettings();
      await ref.read(characterRepositoryProvider).saveSettings(settings.copyWith(voiceMode: VoiceMode.tts));
      if (mounted) showInfo(context, 'Model "${info.id}" terpasang. Suara karakter kini memakai TTS.');
    } on TtsModelFailure catch (e) {
      if (mounted) showInfo(context, e.message);
    } catch (_) {
      if (mounted) showInfo(context, 'Model tidak dapat dipasang.');
    } finally {
      // Pickers on Android copy the file into our cache: remove that copy.
      try {
        await ref.read(receiptTempStoreProvider).deleteIfAppOwned(path);
      } catch (_) {}
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus model suara?'),
        content: const Text('Karakter kembali memakai suara babble. Model bisa diimpor lagi kapan saja.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final wasBundled = ref.read(ttsModelProvider).value?.isBundled ?? false;
      await ref.read(characterVoiceServiceProvider).removeModel();
      // Don't silently reinstall a model the user removed to save space.
      if (wasBundled) await ref.read(characterRepositoryProvider).setBundledVoiceDeclined(true);
      ref.invalidate(ttsModelProvider);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
