import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../app/app.dart';
import '../app/theme.dart';
import '../core/database/app_database.dart';
import '../core/database/connection.dart';
import '../core/errors/failures.dart';
import '../core/security/flutter_secret_store.dart';
import '../features/work_reminder/presentation/work_alarm_host.dart';
import '../features/backup_restore/data/backup_service.dart';
import '../features/backup_restore/presentation/backup_dialogs.dart';
import '../platform/security/secure_window.dart';
import 'providers.dart';

class BootResult {
  const BootResult(this.db, this.cipherName, this.packsRoot);
  final AppDatabase db;
  final String? cipherName;
  final Directory packsRoot;
}

Future<BootResult> boot() async {
  final db = await openAppDatabase(secrets: FlutterSecretStore());
  final cipher = await db.customSelect('PRAGMA cipher').getSingleOrNull();
  final packs = Directory(p.join((await appDataDirectory()).path, 'packs'));
  return BootResult(db, cipher?.data.values.first?.toString(), packs);
}

/// Key-recovery path (TDD §12.1): validate the backup completely first,
/// then move the unreadable database aside (never delete it), create a new
/// database with a fresh key and apply the restore.
Future<String?> recoverFromBackup(RestorePlan plan) async {
  final quarantined = await quarantineDatabase();
  final db = await openAppDatabase(secrets: FlutterSecretStore());
  try {
    await BackupService(db).applyRestore(plan);
  } finally {
    await db.close();
  }
  return quarantined;
}

/// Opens the encrypted database before showing the app. Any failure shows
/// a recovery screen; we never fall back to a new, empty database.
class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key});

  @override
  State<BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<BootstrapApp> {
  late Future<BootResult> _boot = boot();
  int _generation = 0;

  Future<void> _restart() async {
    final current = await _boot.then<BootResult?>((r) => r, onError: (_) => null);
    setState(() {
      _generation++;
      _boot = () async {
        await current?.db.close();
        return boot();
      }();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BootResult>(
      future: _boot,
      builder: (context, snap) {
        if (snap.hasData) {
          final r = snap.data!;
          return ProviderScope(
            key: ValueKey(_generation),
            overrides: [
              databaseProvider.overrideWithValue(r.db),
              cipherNameProvider.overrideWithValue(r.cipherName),
              appRestartProvider.overrideWithValue(_restart),
              packsRootProvider.overrideWithValue(r.packsRoot),
            ],
            child: const _StartupTasks(child: WorkAlarmHost(child: AegisApp())),
          );
        }
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AegisTheme.light(),
          darkTheme: AegisTheme.dark(),
          home: snap.hasError
              ? _RecoveryScreen(
                  error: snap.error!,
                  onRetry: () => setState(() => _boot = boot()),
                )
              : const Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      },
    );
  }
}

/// Processes outbox events left over from a previous session (crash after
/// commit but before side effects ran — TDD §6.3).
class _StartupTasks extends ConsumerStatefulWidget {
  const _StartupTasks({required this.child});
  final Widget child;

  @override
  ConsumerState<_StartupTasks> createState() => _StartupTasksState();
}

class _StartupTasksState extends ConsumerState<_StartupTasks> {
  @override
  void initState() {
    super.initState();
    unawaited(_run());
    // Apply the privacy-screen preference now and whenever it changes.
    ref.listenManual<AsyncValue<bool>>(secureScreenProvider, (_, next) {
      final on = next.value;
      if (on != null) unawaited(SecureWindow.set(on));
    }, fireImmediately: true);
  }

  Future<void> _run() async {
    try {
      // Receipt images left behind by a crash (TDD §10.2 step 8).
      await ref.read(receiptTempStoreProvider).cleanupStale();
    } catch (_) {}
    try {
      await ref.read(outboxDispatcherProvider).drain();
      // Rewards for periods that closed while the app was not running.
      await ref.read(gamificationServiceProvider).tick();
    } catch (_) {
      // Side effects only; never block startup.
    }
    try {
      // First run: copy the bundled voice model to app storage (background).
      final installed = await ref.read(bundledVoiceProvider)?.ensureInstalled();
      if (installed != null) ref.invalidate(ttsModelProvider);
    } catch (_) {
      // Side effects only; never block startup.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _RecoveryScreen extends StatefulWidget {
  const _RecoveryScreen({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  State<_RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<_RecoveryScreen> {
  bool _busy = false;

  bool get _canRestore => widget.error is! EncryptionUnavailableFailure;

  Future<void> _restore() async {
    final files = await FilePicker.pickFiles(dialogTitle: 'Pilih file backup (.ael)');
    if (files.isEmpty || !mounted) return;
    final bytes = await files.first.readAsBytes();
    if (!mounted) return;
    final plan = await askPassphraseAndPrepare(context, bytes);
    if (plan == null || !mounted) return;
    final ok = await confirmRestore(context, plan, replacing: false);
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final moved = await recoverFromBackup(plan);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Restore berhasil'),
          content: Text(moved == null
              ? 'Data dipulihkan.'
              : 'Data dipulihkan. Database lama yang tidak terbaca tidak dihapus dan disimpan sebagai "$moved".'),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Buka aplikasi'))],
        ),
      );
      widget.onRetry();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e is AppFailure ? e.message : 'Restore gagal. Tidak ada data yang dihapus.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    final message = switch (error) {
      AppFailure f => f.message,
      _ => 'Database tidak dapat dibuka. Data lokal tidak diubah.',
    };
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 48, color: Theme.of(context).colorScheme.error),
                const SizedBox(height: 16),
                Text('AegisLedger tidak dapat membuka data', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text('Kode: ${error is AppFailure ? error.code : error.runtimeType}',
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 24),
                Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
                  OutlinedButton(onPressed: _busy ? null : widget.onRetry, child: const Text('Coba lagi')),
                  if (_canRestore)
                    FilledButton.icon(
                      onPressed: _busy ? null : _restore,
                      icon: const Icon(Icons.restore),
                      label: const Text('Pulihkan dari backup'),
                    ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
