import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/errors/failures.dart';
import '../../../core/time/time_zones.dart';
import '../data/backup_service.dart';
import '../domain/backup_container.dart';

/// Create backup: passphrase (twice) → encrypt off-thread → save dialog.
Future<void> runCreateBackup(BuildContext context, WidgetRef ref) async {
  final passphrase = await showDialog<String>(context: context, builder: (_) => const _PassphraseDialog(confirm: true));
  if (passphrase == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final close = _showProgress(context, 'Mengenkripsi backup…');
  try {
    final bytes = await ref.read(backupServiceProvider).createBackup(passphrase);
    close();
    final now = TimeZones.toWallClock(DateTime.now().toUtc(), TimeZones.defaultZone);
    String two(int v) => v.toString().padLeft(2, '0');
    final uri = await FilePicker.saveFile(
      fileName: 'aegisledger_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}.${BackupContainer.fileExtension}',
      bytes: bytes,
      dialogTitle: 'Simpan backup terenkripsi',
    );
    if (uri != null) {
      try {
        await ref.read(gamificationServiceProvider).recordBackup();
      } catch (_) {}
      messenger.showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Backup tersimpan. Simpan passphrase-nya: tanpa passphrase backup tidak bisa dibuka.'),
      ));
    }
  } catch (e) {
    close();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text(e is AppFailure ? e.message : 'Backup gagal dibuat.'),
    ));
  }
}

/// Restore into the running app: pick → passphrase → preview → apply.
Future<void> runRestore(BuildContext context, WidgetRef ref) async {
  final files = await FilePicker.pickFiles(dialogTitle: 'Pilih file backup (.ael)');
  if (files.isEmpty || !context.mounted) return;
  final bytes = await files.first.readAsBytes();
  if (!context.mounted) return;
  final plan = await askPassphraseAndPrepare(context, bytes);
  if (plan == null || !context.mounted) return;
  final ok = await confirmRestore(context, plan, replacing: true);
  if (ok != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final close = _showProgress(context, 'Memulihkan data…');
  try {
    await ref.read(backupServiceProvider).applyRestore(plan);
    close();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Restore selesai: ${plan.transactionCount} transaksi, ${plan.accountCount} akun.'),
    ));
    // Rebuild all providers/streams against the restored data.
    await ref.read(appRestartProvider)();
  } catch (e) {
    close();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text(e is AppFailure ? e.message : 'Restore gagal. Database aktif tidak diubah.'),
    ));
  }
}

/// Asks for the passphrase until the backup decrypts and validates, or the
/// user cancels. Returns the staged plan; nothing has been written yet.
Future<RestorePlan?> askPassphraseAndPrepare(BuildContext context, List<int> bytes) async {
  try {
    BackupContainer.readHeader(bytes);
  } on BackupFormatException catch (e) {
    if (context.mounted) _snack(context, e.message);
    return null;
  }
  String? error;
  while (true) {
    if (!context.mounted) return null;
    final pass = await showDialog<String>(
      context: context,
      builder: (_) => _PassphraseDialog(confirm: false, error: error),
    );
    if (pass == null || !context.mounted) return null;
    final close = _showProgress(context, 'Memeriksa backup…');
    try {
      final plan = await BackupService.prepareRestore(bytes, pass);
      close();
      return plan;
    } on BackupFailure catch (f) {
      close();
      if (f.code != 'backup_auth') {
        if (context.mounted) _snack(context, f.message);
        return null;
      }
      error = f.message;
    }
  }
}

Future<bool?> confirmRestore(BuildContext context, RestorePlan plan, {required bool replacing}) => showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Pulihkan backup ini?'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Dibuat: ${formatDate(plan.createdAtUtc, TimeZones.defaultZone)} '
                  '${formatTime(plan.createdAtUtc, TimeZones.defaultZone)} WIB'),
              Text('${plan.accountCount} akun · ${plan.transactionCount} transaksi'),
              const SizedBox(height: 12),
              const Text('Saldo di backup:', style: TextStyle(fontWeight: FontWeight.w600)),
              for (final e in plan.balances.entries) Text('• ${e.key}: ${formatMoney(e.value)}'),
              const SizedBox(height: 12),
              if (replacing)
                Text(
                  'Semua data di perangkat ini akan DIGANTI dengan isi backup. Buat backup data saat ini lebih dulu jika masih dibutuhkan.',
                  style: TextStyle(color: Theme.of(c).colorScheme.error),
                ),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Pulihkan')),
        ],
      ),
    );

void _snack(BuildContext context, String msg) => ScaffoldMessenger.of(context)
    .showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg)));

VoidCallback _showProgress(BuildContext context, String label) {
  final nav = Navigator.of(context, rootNavigator: true);
  var open = true;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(children: [
          const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3)),
          const SizedBox(width: 16),
          Expanded(child: Text(label)),
        ]),
      ),
    ),
  );
  return () {
    if (open) {
      open = false;
      nav.pop();
    }
  };
}

class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog({required this.confirm, this.error});
  final bool confirm;
  final String? error;

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.error;
  }

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.confirm) {
      if (_a.text.length < BackupContainer.minPassphraseLength) {
        setState(() => _error = 'Minimal ${BackupContainer.minPassphraseLength} karakter.');
        return;
      }
      if (_a.text != _b.text) {
        setState(() => _error = 'Passphrase tidak sama.');
        return;
      }
    }
    Navigator.pop(context, _a.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.confirm ? 'Passphrase backup' : 'Masukkan passphrase backup'),
      content: SizedBox(
        width: 400,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (widget.confirm)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Backup dienkripsi dengan passphrase ini (Argon2id + AES-256-GCM). '
                  'Passphrase tidak disimpan di mana pun; jika lupa, backup tidak bisa dipulihkan.'),
            ),
          TextField(
            controller: _a,
            autofocus: true,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Passphrase',
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            onSubmitted: (_) => widget.confirm ? null : _submit(),
          ),
          if (widget.confirm) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _b,
              obscureText: _obscure,
              decoration: const InputDecoration(labelText: 'Ulangi passphrase'),
              onSubmitted: (_) => _submit(),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _submit, child: Text(widget.confirm ? 'Buat backup' : 'Buka')),
      ],
    );
  }
}
