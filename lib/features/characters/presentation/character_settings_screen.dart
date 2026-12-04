import 'dart:async';

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/database/app_database.dart';
import '../domain/character_models.dart';
import '../domain/reaction_engine.dart';
import 'character_gallery.dart';
import 'character_portrait.dart';
import 'reaction_overlay.dart';
import 'reaction_voice.dart';
import 'tts_section.dart';

class CharacterSettingsScreen extends ConsumerWidget {
  const CharacterSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(characterSettingsProvider).asData?.value ?? const CharacterSettings();
    final prefs = ref.watch(characterPreferencesProvider).asData?.value ?? const <String, CharacterPreference>{};
    final characters = ref.watch(loadedCharactersProvider);
    final repo = ref.read(characterRepositoryProvider);
    void save(CharacterSettings s) => repo.saveSettings(s);

    return Scaffold(
      appBar: AppBar(title: const Text('Karakter & suara')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 48),
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.forum_outlined),
            title: const Text('Reaksi karakter'),
            subtitle: const Text('Karakter menanggapi transaksi. Mematikannya tidak mengubah data keuangan.'),
            value: settings.enabled,
            onChanged: (v) => save(settings.copyWith(enabled: v)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.record_voice_over_outlined),
            title: const Text('Suara'),
            subtitle: const Text('Matikan untuk mode teks saja'),
            value: !settings.voiceMuted,
            onChanged: settings.enabled ? (v) => save(settings.copyWith(voiceMuted: !v)) : null,
          ),
          ListTile(
            leading: const Icon(Icons.volume_up_outlined),
            title: const Text('Volume suara'),
            subtitle: Slider(
              value: settings.volume,
              onChanged: settings.enabled && !settings.voiceMuted ? (v) => save(settings.copyWith(volume: v)) : null,
            ),
          ),
          const TtsSection(),
          ListTile(
            leading: const Icon(Icons.tune),
            title: const Text('Frekuensi kemunculan'),
            trailing: DropdownButton<ReactionFrequency>(
              value: settings.frequency,
              underline: const SizedBox.shrink(),
              items: [for (final f in ReactionFrequency.values) DropdownMenuItem(value: f, child: Text(f.label))],
              onChanged: settings.enabled ? (f) => save(settings.copyWith(frequency: f)) : null,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Jeda antar-reaksi'),
            trailing: DropdownButton<int>(
              value: const [0, 15, 60, 300, 1800].contains(settings.cooldownSeconds) ? settings.cooldownSeconds : 15,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: 0, child: Text('Tanpa jeda')),
                DropdownMenuItem(value: 15, child: Text('15 detik')),
                DropdownMenuItem(value: 60, child: Text('1 menit')),
                DropdownMenuItem(value: 300, child: Text('5 menit')),
                DropdownMenuItem(value: 1800, child: Text('30 menit')),
              ],
              onChanged: settings.enabled ? (v) => save(settings.copyWith(cooldownSeconds: v)) : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedButton<GenderFilter>(
              segments: const [
                ButtonSegment(value: GenderFilter.all, label: Text('Semua')),
                ButtonSegment(value: GenderFilter.female, label: Text('Perempuan')),
                ButtonSegment(value: GenderFilter.male, label: Text('Laki-laki')),
              ],
              selected: {settings.genderFilter},
              onSelectionChanged: settings.enabled ? (s) => save(settings.copyWith(genderFilter: s.first)) : null,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Gaya art'),
            subtitle: const Text('Sprite half-body ala visual novel, atau potret chibi.'),
            trailing: SegmentedButton<ArtStyle>(
              showSelectedIcon: false,
              segments: [for (final a in ArtStyle.values) ButtonSegment(value: a, label: Text(a.label))],
              selected: {settings.artStyle},
              onSelectionChanged: (s) => save(settings.copyWith(artStyle: s.first)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.fullscreen),
            title: const Text('Tampilan reaksi'),
            subtitle: const Text('Layar penuh ala visual novel (tetap tampil sampai disentuh), atau kartu kecil yang hilang sendiri.'),
            trailing: SegmentedButton<ReactionDisplay>(
              showSelectedIcon: false,
              segments: [for (final d in ReactionDisplay.values) ButtonSegment(value: d, label: Text(d.label))],
              selected: {settings.display},
              onSelectionChanged: (s) => save(settings.copyWith(display: s.first)),
            ),
          ),
          const _Header('Roster'),
          characters.when(
            loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            error: (e, _) => const ListTile(title: Text('Karakter tidak dapat dimuat.')),
            data: (list) {
              if (list.isEmpty) {
                return const ListTile(title: Text('Belum ada pack karakter aktif.'));
              }
              final byFranchise = <String, List<LoadedCharacter>>{};
              for (final c in list) {
                (byFranchise[c.profile.franchise] ??= []).add(c);
              }
              return Column(children: [
                for (final e in byFranchise.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(e.key, style: Theme.of(context).textTheme.labelLarge),
                    ),
                  ),
                  for (final c in e.value) _RosterTile(character: c, pref: prefs[c.profile.key], settings: settings),
                ],
              ]);
            },
          ),
          const _Header('Pack konten'),
          const _PackSection(),
        ],
      ),
    );
  }
}

class _RosterTile extends ConsumerWidget {
  const _RosterTile({required this.character, required this.pref, required this.settings});
  final LoadedCharacter character;
  final CharacterPreference? pref;
  final CharacterSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = character.profile;
    final enabled = pref?.enabled ?? true;
    final tier = p.clampTier(pref?.tier ?? AffectionTier.friendly);
    final repo = ref.read(characterRepositoryProvider);
    final filteredOut = switch (settings.genderFilter) {
      GenderFilter.all => false,
      GenderFilter.female => p.gender != CharacterGender.female,
      GenderFilter.male => p.gender != CharacterGender.male,
    };

    return ListTile(
      enabled: !filteredOut,
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => CharacterGalleryScreen(characterKey: p.key))),
      leading: CharacterPortrait(character: character, size: 56, radius: 12),
      title: Text(p.displayName),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (p.tagline != null) Text(p.tagline!, maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          DropdownButton<AffectionTier>(
            value: tier,
            isDense: true,
            items: [
              for (final t in p.supportedTiers) DropdownMenuItem(value: t, child: Text(t.label, style: const TextStyle(fontSize: 13))),
            ],
            onChanged: filteredOut
                ? null
                : (t) => repo.savePreference(CharacterPreference(characterKey: p.key, enabled: enabled, tier: t!)),
          ),
          TextButton.icon(
            onPressed: filteredOut ? null : () => _preview(context, ref, tier),
            icon: const Icon(Icons.play_circle_outline, size: 18),
            label: const Text('Coba'),
          ),
        ]),
      ]),
      isThreeLine: true,
      trailing: Switch(
        value: enabled,
        onChanged: filteredOut
            ? null
            : (v) => repo.savePreference(CharacterPreference(characterKey: p.key, enabled: v, tier: tier)),
      ),
    );
  }

  Future<void> _preview(BuildContext context, WidgetRef ref, AffectionTier tier) async {
    // Preview uses the same engine as real reactions, restricted to this
    // character, with frequency/cooldown ignored.
    final contexts = [ReactionContexts.greeting, ReactionContexts.income, ReactionContexts.expenseImpulsive, ReactionContexts.goalCompleted];
    final ctx = contexts[DateTime.now().millisecond % contexts.length];
    final r = ReactionEngine.resolve(
      eventId: 'preview-${DateTime.now().microsecondsSinceEpoch}',
      context: ctx,
      characters: [character],
      preferences: {character.profile.key: CharacterPreference(characterKey: character.profile.key, enabled: true, tier: tier)},
      settings: settings.copyWith(enabled: true, genderFilter: GenderFilter.all),
      nowUtc: DateTime.now().toUtc(),
      ignoreFrequency: true,
    );
    if (r == null || !context.mounted) return;
    var open = true;
    unawaited(speakReaction(ref, r, isCurrent: () => open));
    await showReactionPreview(context, r, settings.display);
    open = false;
    unawaited(ref.read(voicePlayerProvider).stop());
  }
}

class _PackSection extends ConsumerWidget {
  const _PackSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packs = ref.watch(installedPacksProvider).asData?.value ?? const <InstalledPackRow>[];
    final store = ref.read(packStoreProvider);
    return Column(children: [
      for (final p in packs)
        ListTile(
          leading: Icon(p.source == 'bundled' ? Icons.inventory_2_outlined : Icons.folder_zip_outlined),
          title: Text(p.displayName),
          subtitle: Text('${p.packId} · v${p.version} · ${p.source == 'bundled' ? 'bawaan' : 'diimpor'}'),
          onTap: () => _showLicense(context, p),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Switch(value: p.enabled, onChanged: (v) => store.setEnabled(p.packId, v)),
            if (p.source != 'bundled')
              IconButton(
                tooltip: 'Hapus pack',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Hapus pack?'),
                      content: const Text('Aset dan preferensi karakter dari pack ini dihapus. Data keuangan tidak tersentuh.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
                      ],
                    ),
                  );
                  if (ok == true) await store.uninstall(p.packId);
                },
              ),
          ]),
        ),
      ListTile(
        leading: const Icon(Icons.upload_file),
        title: const Text('Impor pack (.zip)'),
        subtitle: const Text('Pack buatan sendiri: gambar & suara milikmu. Lihat docs/content_pack_spec.md.'),
        onTap: () async {
          final files = await FilePicker.pickFiles(dialogTitle: 'Pilih character pack (.zip)');
          if (files.isEmpty) return;
          final bytes = await files.first.readAsBytes();
          try {
            final m = await store.install(bytes);
            if (context.mounted) showInfo(context, 'Pack "${m.displayName}" terpasang (${m.characterIds.length} karakter).');
          } catch (e) {
            if (context.mounted) showError(context, e);
          }
        },
      ),
    ]);
  }

  void _showLicense(BuildContext context, InstalledPackRow p) {
    final lic = (jsonDecode(p.licenseJson) as Map).cast<String, Object?>();
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(p.displayName),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final e in lic.entries) Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('${e.key}: ${e.value}'),
          ),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tutup'))],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Text(text,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}
