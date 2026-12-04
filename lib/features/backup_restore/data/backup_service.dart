import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/failures.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import '../../ledger/domain/ledger_transaction.dart';
import '../domain/backup_container.dart';

typedef TableRows = Map<String, List<Map<String, Object?>>>;

/// Summary shown to the user before a restore is applied.
class RestorePlan {
  RestorePlan._({
    required this.createdAtUtc,
    required this.schemaVersion,
    required this.rowCounts,
    required this.balances,
    required this.tables,
  });

  final DateTime createdAtUtc;
  final int schemaVersion;
  final Map<String, int> rowCounts;

  /// account name → balance (minor units), computed on the staged copy.
  final Map<String, int> balances;
  final TableRows tables;

  int get transactionCount => rowCounts['transactions'] ?? 0;
  int get accountCount => rowCounts['accounts'] ?? 0;
}

/// Encrypted portable backup & verified restore (Milestone 2, TDD §12.2).
///
/// The payload is a *logical* snapshot (rows per table + per-table SHA-256)
/// rather than the raw database file: the file is encrypted with the
/// device key, which must never leave the device, while the backup must be
/// restorable elsewhere with only the passphrase.
class BackupService {
  BackupService(this._db, {this.kdf = BackupContainer.defaultKdf});

  final AppDatabase _db;
  final KdfParams kdf;

  static const payloadFormat = 'aegis.logical.v1';

  /// Parent tables first. Character packs are not part of v1 backups
  /// (TDD §12.2: excluded unless redistribution rights allow it).
  static const tableOrder = [
    'app_settings',
    'accounts',
    'categories',
    'transactions',
    'transaction_splits',
    'transaction_tags',
    'domain_events',
    'character_preferences', // schema v2
    'budgets', // schema v3
    'budget_alerts',
    'goals',
    'goal_contributions',
    'xp_entries',
    'daily_checkins',
    'user_achievements',
  ];

  // ------------------------------------------------------------------ backup

  Future<Uint8List> createBackup(String passphrase, {DateTime? nowUtc}) async {
    _checkPassphrase(passphrase);
    final now = (nowUtc ?? DateTime.now().toUtc());
    final tables = await _db.transaction(() async {
      final out = <String, List<Map<String, Object?>>>{};
      for (final t in tableOrder) {
        final rows = await _db.customSelect('SELECT * FROM $t ORDER BY rowid').get();
        out[t] = [for (final r in rows) Map<String, Object?>.of(r.data)];
      }
      return out;
    });

    final payload = <String, Object?>{
      'manifest': {
        'format': payloadFormat,
        'schema_version': _db.schemaVersion,
        'created_at': now.toIso8601String(),
        'tables': {
          for (final e in tables.entries) e.key: {'rows': e.value.length, 'sha256': checksum(e.value)},
        },
      },
      'tables': tables,
    };
    return _sealOffThread(utf8.encode(jsonEncode(payload)), passphrase, kdf, now, _db.schemaVersion);
  }

  /// Argon2id is CPU/memory heavy: never run it on the UI isolate (TDD §13).
  /// Static so the isolate closure cannot capture `this` (the DB handle).
  static Future<Uint8List> _sealOffThread(
      List<int> bytes, String passphrase, KdfParams params, DateTime now, int schema) {
    return Isolate.run(() => BackupContainer.seal(
          payload: bytes,
          passphrase: passphrase,
          kdf: params,
          createdAtUtc: now,
          extraHeader: {'app': 'AegisLedger', 'schema_version': schema},
        ));
  }

  // ----------------------------------------------------------------- restore

  /// Decrypts, validates and stages the backup in a throw-away in-memory
  /// database. Nothing on disk is touched.
  static Future<RestorePlan> prepareRestore(List<int> fileBytes, String passphrase) async {
    final Uint8List clear;
    try {
      final input = Uint8List.fromList(fileBytes);
      clear = await Isolate.run(() => BackupContainer.open(input, passphrase));
    } on BackupAuthException catch (e) {
      throw BackupFailure('backup_auth', e.message);
    } on BackupFormatException catch (e) {
      throw BackupFailure('backup_format', e.message);
    }

    final Map<String, Object?> payload;
    try {
      payload = (jsonDecode(utf8.decode(clear)) as Map).cast<String, Object?>();
    } catch (_) {
      throw const BackupFailure('backup_payload', 'Isi backup tidak dapat dibaca.');
    }
    final manifest = _map(payload['manifest']);
    if (manifest['format'] != payloadFormat) {
      throw const BackupFailure('backup_payload', 'Format isi backup tidak dikenali.');
    }
    final schema = manifest['schema_version'];
    final staging = AppDatabase(NativeDatabase.memory());
    try {
      if (schema is! int || schema < 1 || schema > staging.schemaVersion) {
        throw const BackupFailure('backup_newer', 'Backup dibuat oleh versi aplikasi yang lebih baru. Perbarui aplikasi.');
      }

      final tablesJson = _map(payload['tables']);
      final manifestTables = _map(manifest['tables']);
      final tables = <String, List<Map<String, Object?>>>{};
      final counts = <String, int>{};
      for (final t in tableOrder) {
        // Older backups (e.g. schema v1) predate some tables: restore them empty.
        if (schema < (AppDatabase.tablesAddedIn[t] ?? 1)) {
          if (tablesJson.containsKey(t)) {
            throw BackupFailure('backup_payload', 'Tabel $t tidak seharusnya ada di backup v$schema.');
          }
          tables[t] = const [];
          counts[t] = 0;
          continue;
        }
        final raw = tablesJson[t];
        final meta = _map(manifestTables[t]);
        if (raw is! List) throw BackupFailure('backup_payload', 'Tabel $t tidak ada di backup.');
        final rows = [for (final r in raw) _row(r, t)];
        if (meta['rows'] != rows.length || meta['sha256'] != checksum(rows)) {
          throw BackupFailure('backup_checksum', 'Checksum tabel $t tidak cocok.');
        }
        tables[t] = rows;
        counts[t] = rows.length;
      }
      if (tablesJson.keys.any((k) => !tableOrder.contains(k))) {
        throw const BackupFailure('backup_payload', 'Backup berisi tabel yang tidak dikenal.');
      }

      await _replaceAll(staging, tables);
      final balances = await _balances(staging);

      return RestorePlan._(
        createdAtUtc: DateTime.parse(manifest['created_at'] as String).toUtc(),
        schemaVersion: schema,
        rowCounts: counts,
        balances: balances,
        tables: tables,
      );
    } on AppFailure {
      rethrow;
    } catch (_) {
      // Any SQL constraint failure while staging = invalid backup.
      throw const BackupFailure('backup_integrity', 'Data backup tidak lolos pemeriksaan integritas.');
    } finally {
      await staging.close();
    }
  }

  /// Replaces all ledger data with [plan] in ONE database transaction:
  /// either everything is restored or the active database is unchanged.
  Future<void> applyRestore(RestorePlan plan) async {
    try {
      // Integrity is verified INSIDE the transaction, before COMMIT.
      await _replaceAll(_db, plan.tables);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const BackupFailure('restore_failed', 'Restore gagal. Database aktif tidak diubah.');
    }
    _db.markTablesUpdated(_db.allTables);
  }

  // ----------------------------------------------------------------- helpers

  static Future<void> _replaceAll(AppDatabase db, TableRows tables) async {
    final columnsByTable = <String, Set<String>>{};
    for (final t in tableOrder) {
      final info = await db.customSelect('PRAGMA table_info($t)').get();
      columnsByTable[t] = {for (final r in info) r.read<String>('name')};
    }
    await db.transaction(() async {
      // FK checks run at COMMIT, so table order within the batch is free.
      await db.customStatement('PRAGMA defer_foreign_keys = ON');
      await db.batch((b) {
        for (final t in tableOrder.reversed) {
          b.customStatement('DELETE FROM $t');
        }
        for (final t in tableOrder) {
          final allowed = columnsByTable[t]!;
          for (final row in tables[t] ?? const <Map<String, Object?>>[]) {
            final cols = row.keys.toList();
            for (final c in cols) {
              if (!allowed.contains(c)) {
                // Column names are interpolated into SQL: allow-list only.
                throw const BackupFailure('backup_payload', 'Backup berisi kolom yang tidak dikenal.');
              }
            }
            b.customStatement(
              'INSERT INTO $t (${cols.map((c) => '"$c"').join(', ')}) VALUES (${List.filled(cols.length, '?').join(', ')})',
              [for (final c in cols) row[c]],
            );
          }
        }
      });
      await _verifyIntegrity(db); // throwing here rolls everything back
    });
  }

  static Future<void> _verifyIntegrity(AppDatabase db) async {
    Future<int> count(String sql) async => (await db.customSelect(sql).getSingle()).data.values.first as int;

    final integrity = await db.customSelect('PRAGMA integrity_check').get();
    if (integrity.length != 1 || integrity.first.data.values.first != 'ok') {
      throw const BackupFailure('backup_integrity', 'Pemeriksaan integritas database gagal.');
    }
    if ((await db.customSelect('PRAGMA foreign_key_check').get()).isNotEmpty) {
      throw const BackupFailure('backup_integrity', 'Relasi data di backup tidak konsisten.');
    }

    String inList(Iterable<Enum> values) => values.map((e) => "'${e.name}'").join(',');
    final checks = <String, String>{
      'enum transaksi tidak valid':
          'SELECT COUNT(*) FROM transactions WHERE type NOT IN (${inList(TransactionType.values)}) '
              'OR status NOT IN (${inList(TransactionStatus.values)})',
      'enum akun tidak valid': 'SELECT COUNT(*) FROM accounts WHERE type NOT IN (${inList(AccountType.values)})',
      'enum kategori tidak valid': 'SELECT COUNT(*) FROM categories WHERE kind NOT IN (${inList(CategoryKind.values)})',
      'total rincian tidak sama dengan nominal': '''
SELECT COUNT(*) FROM transactions t WHERE t.type <> 'transfer' AND t.amount_minor <>
  COALESCE((SELECT SUM(s.amount_minor) FROM transaction_splits s WHERE s.transaction_id = t.id), 0)''',
      'transfer memiliki kategori':
          "SELECT COUNT(*) FROM transaction_splits s JOIN transactions t ON t.id = s.transaction_id WHERE t.type = 'transfer'",
      'alokasi target tidak valid': "SELECT COUNT(*) FROM goal_contributions WHERE status NOT IN "
          "('confirmed','pending','dismissed','reversed') OR amount_minor = 0",
      'anggaran tidak valid': "SELECT COUNT(*) FROM budgets b JOIN categories c ON c.id = b.category_id "
          "WHERE c.kind <> 'expense' OR b.limit_minor <= 0",
      'mata uang transaksi berbeda dengan akun':
          'SELECT COUNT(*) FROM transactions t JOIN accounts a ON a.id = t.account_id WHERE a.currency_code <> t.currency_code',
    };
    for (final c in checks.entries) {
      if (await count(c.value) != 0) {
        throw BackupFailure('backup_integrity', 'Backup tidak valid: ${c.key}.');
      }
    }
  }

  static Future<Map<String, int>> _balances(AppDatabase db) async {
    final rows = await db.customSelect('''
SELECT a.name AS name, a.opening_balance_minor + COALESCE((
  SELECT SUM(CASE
    WHEN t.type = 'income' AND t.account_id = a.id THEN t.amount_minor
    WHEN t.type = 'expense' AND t.account_id = a.id THEN -t.amount_minor
    WHEN t.type = 'transfer' AND t.account_id = a.id THEN -t.amount_minor
    WHEN t.type = 'transfer' AND t.counter_account_id = a.id THEN t.amount_minor
    ELSE 0 END)
  FROM transactions t WHERE t.status = 'posted' AND (t.account_id = a.id OR t.counter_account_id = a.id)), 0) AS balance
FROM accounts a ORDER BY a.sort_order, a.name''').get();
    return {for (final r in rows) r.read<String>('name'): r.read<int>('balance')};
  }

  static Map<String, Object?> _map(Object? v) {
    if (v is Map) return v.cast<String, Object?>();
    throw const BackupFailure('backup_payload', 'Struktur isi backup tidak valid.');
  }

  static Map<String, Object?> _row(Object? v, String table) {
    final m = _map(v);
    for (final value in m.values) {
      if (value != null && value is! int && value is! String && value is! double) {
        throw BackupFailure('backup_payload', 'Nilai tidak valid di tabel $table.');
      }
    }
    return m;
  }

  /// SHA-256 over the canonical JSON of a table's rows.
  static String checksum(List<Map<String, Object?>> rows) =>
      crypto.sha256.convert(utf8.encode(jsonEncode(rows))).toString();

  static void _checkPassphrase(String p) {
    if (p.length < BackupContainer.minPassphraseLength) {
      throw const BackupFailure('passphrase_weak',
          'Passphrase minimal ${BackupContainer.minPassphraseLength} karakter.');
    }
  }
}
