import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/time/time_zones.dart';
import '../../categories/domain/category.dart';
import '../../backup_restore/presentation/backup_dialogs.dart';
import '../../categories/presentation/category_style.dart';
import '../../characters/presentation/character_settings_screen.dart';
import '../../work_reminder/presentation/work_reminder_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    final cipher = ref.watch(cipherNameProvider);
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        const _Header('Umum'),
        ListTile(
          leading: const Icon(Icons.public),
          title: const Text('Zona waktu laporan'),
          subtitle: Text(tz),
          trailing: DropdownButton<String>(
            value: tz,
            underline: const SizedBox.shrink(),
            items: [for (final z in TimeZones.supported) DropdownMenuItem(value: z, child: Text(z))],
            onChanged: (z) {
              if (z != null) ref.read(settingsRepositoryProvider).setTimezone(z);
            },
          ),
        ),
        ListTile(
          leading: const Icon(Icons.category),
          title: const Text('Kategori'),
          subtitle: const Text('Tambah kategori atau arsipkan yang tidak dipakai'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CategoriesScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.face_retouching_natural),
          title: const Text('Karakter & suara'),
          subtitle: const Text('Roster, tingkat afeksi, suara, frekuensi, pack konten'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const CharacterSettingsScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.alarm),
          title: const Text('Pengingat absen kerja'),
          subtitle: const Text('Alarm absen masuk & pulang, dibawakan karakter; rekap telat & tidak masuk'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () =>
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WorkReminderScreen())),
        ),
        const _Header('Gamification'),
        SwitchListTile(
          secondary: const Icon(Icons.emoji_events_outlined),
          title: const Text('XP, streak & achievement'),
          subtitle: const Text('Matikan kapan saja; ledger, anggaran, dan target tidak terpengaruh.'),
          value: ref.watch(gamificationEnabledProvider).asData?.value ?? true,
          onChanged: (v) => ref.read(gamificationServiceProvider).setEnabled(v),
        ),
        ListTile(
          leading: const Icon(Icons.restart_alt),
          title: const Text('Reset progres'),
          subtitle: const Text('Hapus XP, streak, dan achievement. Data keuangan tetap aman.'),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Reset progres gamification?'),
                content: const Text('XP, riwayat streak, dan achievement akan dihapus. Transaksi, anggaran, '
                    'dan target tidak berubah. Tindakan ini tidak bisa dibatalkan.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Reset')),
                ],
              ),
            );
            if (ok != true) return;
            try {
              await ref.read(gamificationServiceProvider).reset();
              if (context.mounted) showInfo(context, 'Progres direset.');
            } catch (e) {
              if (context.mounted) showError(context, e);
            }
          },
        ),
        const _Header('Keamanan & privasi'),
        ListTile(
          leading: Icon(cipher == null ? Icons.lock_open : Icons.lock, color: cipher == null ? Theme.of(context).colorScheme.error : null),
          title: const Text('Enkripsi database'),
          subtitle: Text(cipher == null
              ? 'Tidak aktif'
              : 'Aktif · SQLite3MultipleCiphers ($cipher). Kunci disimpan di secure storage perangkat.'),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.visibility_off_outlined),
          title: const Text('Layar privasi'),
          subtitle: const Text('Android: sembunyikan isi aplikasi di daftar Recents dan blokir screenshot/rekam layar.'),
          value: ref.watch(secureScreenProvider).value ?? true,
          onChanged: (v) => ref.read(settingsRepositoryProvider).setSecureScreen(v),
        ),
        const ListTile(
          leading: Icon(Icons.cloud_off),
          title: Text('Offline-first'),
          subtitle: Text('Tidak ada akun, server, analytics, atau telemetry. Semua data tersimpan di perangkat ini.'),
        ),
        const _Header('Backup & restore'),
        ListTile(
          leading: const Icon(Icons.backup),
          title: const Text('Buat backup terenkripsi'),
          subtitle: const Text('File .ael dilindungi passphrase. Bisa dipulihkan di perangkat lain.'),
          onTap: () => runCreateBackup(context, ref),
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: const Text('Pulihkan dari backup'),
          subtitle: const Text('Diperiksa penuh dulu; data saat ini hanya diganti jika backup valid.'),
          onTap: () => runRestore(context, ref),
        ),
        const _Header('Tentang'),
        const ListTile(
          leading: Icon(Icons.shield),
          title: Text('AegisLedger'),
          subtitle: Text('v0.8.2 · ledger, backup & laporan, target & gamification, karakter, scan struk, suara TTS, pengingat absen kerja'),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  CategoryKind _kind = CategoryKind.expense;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allCategoriesProvider).asData?.value ?? const <Category>[];
    final list = all.where((c) => c.kind == _kind).toList();
    final parents = list.where((c) => c.parentId == null).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context, parents.where((p) => p.isActive).toList()),
        icon: const Icon(Icons.add),
        label: const Text('Kategori'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<CategoryKind>(
              segments: const [
                ButtonSegment(value: CategoryKind.expense, label: Text('Pengeluaran')),
                ButtonSegment(value: CategoryKind.income, label: Text('Pemasukan')),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
          ),
          for (final p in parents) ...[
            _tile(p, indent: false),
            for (final c in list.where((c) => c.parentId == p.id)) _tile(c, indent: true, parentName: p.name),
          ],
        ],
      ),
    );
  }

  Widget _tile(Category c, {required bool indent, String? parentName}) => ListTile(
        contentPadding: const EdgeInsets.only(left: 16, right: 8),
        enabled: c.isActive,
        leading: CategoryAvatar(iconKey: c.iconKey, colorKey: c.colorKey, size: 36),
        title: Text(c.name),
        subtitle: Text([
          if (indent && parentName != null) 'Bagian dari $parentName',
          if (c.isSystem) 'Bawaan',
          if (c.isArchived) 'Diarsipkan',
        ].join(' · ')),
        trailing: IconButton(
          tooltip: c.isArchived ? 'Aktifkan' : 'Arsipkan',
          icon: Icon(c.isArchived ? Icons.unarchive : Icons.archive_outlined),
          onPressed: () async {
            try {
              await ref.read(ledgerServiceProvider).setCategoryArchived(c.id, !c.isArchived);
            } catch (e) {
              if (mounted) showError(context, e);
            }
          },
        ),
      );

  Future<void> _create(BuildContext context, List<Category> parents) async {
    final name = TextEditingController();
    String? parentId;
    var icon = 'label';
    var color = 'grey';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(_kind == CategoryKind.expense ? 'Kategori pengeluaran' : 'Kategori pemasukan'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Nama')),
                const SizedBox(height: 12),
                DropdownButton<String?>(
                  value: parentId,
                  isExpanded: true,
                  hint: const Text('Tanpa induk'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Tanpa induk')),
                    for (final p in parents) DropdownMenuItem<String?>(value: p.id, child: Text('Sub dari ${p.name}')),
                  ],
                  onChanged: (v) => setLocal(() => parentId = v),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 4, runSpacing: 4, children: [
                  for (final k in CategoryStyle.icons.keys)
                    IconButton(
                      isSelected: icon == k,
                      onPressed: () => setLocal(() => icon = k),
                      icon: Icon(CategoryStyle.icon(k)),
                    ),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final k in CategoryStyle.colors.keys)
                    GestureDetector(
                      onTap: () => setLocal(() => color = k),
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: CategoryStyle.color(k),
                        child: color == k ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                      ),
                    ),
                ]),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    final text = name.text;
    name.dispose();
    if (ok != true) return;
    try {
      await ref.read(ledgerServiceProvider).createCategory(
            name: text,
            kind: _kind,
            parentId: parentId,
            iconKey: icon,
            colorKey: color,
          );
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}
