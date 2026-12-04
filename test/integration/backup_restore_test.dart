import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/core/database/connection.dart';
import 'package:aegis_ledger/core/errors/failures.dart';
import 'package:aegis_ledger/core/time/report_period.dart';
import 'package:aegis_ledger/features/accounts/domain/account.dart';
import 'package:aegis_ledger/features/backup_restore/data/backup_service.dart';
import 'package:aegis_ledger/features/backup_restore/domain/backup_container.dart';
import 'package:aegis_ledger/features/categories/domain/category.dart';
import 'package:aegis_ledger/features/ledger/application/ledger_service.dart';
import 'package:aegis_ledger/features/ledger/data/drift_ledger_store.dart';
import 'package:aegis_ledger/features/ledger/data/ledger_queries.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const pass = 'kuda-terbang-42!';
// Tiny Argon2id cost for tests only; production uses BackupContainer.defaultKdf.
const fastKdf = KdfParams(memoryKib: 64, iterations: 1, parallelism: 1);
const tz = 'Asia/Jakarta';

Future<AppDatabase> seeded() async {
  final db = AppDatabase(NativeDatabase.memory());
  final svc = LedgerService(store: DriftLedgerStore(db));
  final wallet = await svc.createAccount(name: 'Dompet', type: AccountType.cash, openingBalanceMinor: 250000);
  final bank = await svc.createAccount(name: 'BCA', type: AccountType.bank);
  final at = DateTime.utc(2026, 11, 10, 5);
  await svc.post(TransactionDraft.simple(
      type: TransactionType.income, amountMinor: 8000000, currencyCode: 'IDR', accountId: bank.id,
      categoryId: 'sys.inc.salary', occurredAtUtc: at, timezoneId: tz));
  await svc.post(TransactionDraft(
      type: TransactionType.expense, amountMinor: 75000, currencyCode: 'IDR', accountId: wallet.id,
      occurredAtUtc: at, timezoneId: tz, merchant: 'Indomaret', tags: const ['needs'],
      splits: const [
        SplitLine(categoryId: 'sys.exp.groceries', amountMinor: 60000),
        SplitLine(categoryId: 'sys.exp.food', amountMinor: 15000),
      ]));
  await svc.post(TransactionDraft(
      type: TransactionType.transfer, amountMinor: 500000, currencyCode: 'IDR', accountId: bank.id,
      counterAccountId: wallet.id, occurredAtUtc: at, timezoneId: tz));
  final voided = await svc.post(TransactionDraft.simple(
      type: TransactionType.expense, amountMinor: 999, currencyCode: 'IDR', accountId: wallet.id,
      categoryId: 'sys.exp.games', occurredAtUtc: at, timezoneId: tz));
  await svc.voidTransaction(voided.id);
  await svc.createCategory(name: 'Kopi', kind: CategoryKind.expense, parentId: 'sys.exp.food');
  return db;
}

Future<Map<String, Object?>> fingerprint(AppDatabase db) async {
  final q = LedgerQueries(db);
  final balances = await q.watchAccountBalances(includeArchived: true).first;
  final cf = await q.watchCashFlow(ReportPeriod.month(2026, 11, tz)).first;
  final cats = await q.watchCategoryTotals(ReportPeriod.month(2026, 11, tz), TransactionType.expense).first;
  final rows = <String, Object?>{};
  for (final t in BackupService.tableOrder) {
    rows[t] = (await db.customSelect('SELECT * FROM $t ORDER BY rowid').get()).map((r) => r.data).toList();
  }
  return {
    'balances': {for (final b in balances) b.account.name: b.balanceMinor},
    'income': cf.incomeMinor,
    'expense': cf.expenseMinor,
    'categories': {for (final c in cats) c.categoryId: c.totalMinor},
    'rows': jsonEncode(rows),
  };
}

void main() {
  late AppDatabase source;
  late Uint8List backup;

  setUpAll(() async {
    source = await seeded();
    backup = await BackupService(source, kdf: fastKdf).createBackup(pass);
  });
  tearDownAll(() => source.close());

  test('container: magic header, plaintext metadata only', () {
    expect(ascii.decode(backup.sublist(0, 9)), 'AELBACKUP');
    final h = BackupContainer.readHeader(backup);
    expect(h.kdf.memoryKib, fastKdf.memoryKib);
    expect(h.salt.length, 16);
    expect(h.nonce.length, 12);
    final asText = latin1.decode(backup);
    expect(asText, isNot(contains('Indomaret')));
    expect(asText, isNot(contains('Dompet')));
  });

  test('acceptance 7: restore on a clean install yields identical balances and statements', () async {
    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    final plan = await BackupService.prepareRestore(backup, pass);
    expect(plan.transactionCount, 4);
    expect(plan.balances, {'Dompet': 250000 - 75000 + 500000, 'BCA': 8000000 - 500000});
    await BackupService(target).applyRestore(plan);
    expect(await fingerprint(target), await fingerprint(source));
  });

  test('restore replaces existing data on a non-empty install', () async {
    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    final svc = LedgerService(store: DriftLedgerStore(target));
    await svc.createAccount(name: 'Akun lain', type: AccountType.other, openingBalanceMinor: 1);
    await BackupService(target).applyRestore(await BackupService.prepareRestore(backup, pass));
    expect(await fingerprint(target), await fingerprint(source));
  });

  group('rejections never touch the active database', () {
    late AppDatabase active;
    late Map<String, Object?> before;

    setUp(() async {
      active = await seeded();
      before = await fingerprint(active);
    });
    tearDown(() => active.close());

    Future<void> expectFailure(Future<Object?> f, String code) async {
      await expectLater(f, throwsA(isA<BackupFailure>().having((e) => e.code, 'code', code)));
      expect(await fingerprint(active), before);
    }

    test('wrong passphrase', () => expectFailure(BackupService.prepareRestore(backup, 'salah-passphrase'), 'backup_auth'));

    test('tampered header (AAD) is detected', () {
      final t = Uint8List.fromList(backup);
      // Change a header field that stays well-formed, so only the GCM
      // authentication (header = AAD) can notice.
      final i = latin1.decode(t).indexOf('AegisLedger');
      t[i] = 0x61; // 'A' -> 'a'
      expect(BackupContainer.readHeader(t).raw['app'], 'aegisLedger');
      return expectFailure(BackupService.prepareRestore(t, pass), 'backup_auth');
    });

    test('tampered ciphertext is detected', () {
      final t = Uint8List.fromList(backup);
      t[t.length - 40] ^= 0x01;
      return expectFailure(BackupService.prepareRestore(t, pass), 'backup_auth');
    });

    test('truncated / foreign files', () async {
      await expectFailure(BackupService.prepareRestore(backup.sublist(0, 30), pass), 'backup_format');
      await expectFailure(BackupService.prepareRestore(utf8.encode('PK\u0003\u0004 not a backup'), pass), 'backup_format');
    });

    test('hostile KDF parameters are refused before key derivation', () async {
      final h = utf8.encode(jsonEncode({
        'format_version': 1,
        'kdf': {'id': 'argon2id', 'memory_kib': 1 << 30, 'iterations': 1, 'parallelism': 1, 'salt': base64Encode(List.filled(16, 1))},
        'cipher': 'aes-256-gcm',
        'nonce': base64Encode(List.filled(12, 2)),
        'compression': 'gzip',
        'created_at': '2026-11-29T00:00:00Z',
      }));
      final len = ByteData(4)..setUint32(0, h.length);
      final file = [...ascii.encode('AELBACKUP'), 1, ...len.buffer.asUint8List(), ...h, ...List.filled(32, 0)];
      await expectFailure(BackupService.prepareRestore(file, pass), 'backup_format');
    });

    Future<Uint8List> resealed(void Function(Map<String, dynamic> payload) mutate, {bool fixChecksums = true}) async {
      final clear = await BackupContainer.open(backup, pass);
      final payload = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
      mutate(payload);
      if (fixChecksums) {
        // An attacker who knows the passphrase can recompute checksums;
        // the integrity checks must still catch inconsistent data.
        final tables = payload['tables'] as Map<String, dynamic>;
        final meta = (payload['manifest'] as Map<String, dynamic>)['tables'] as Map<String, dynamic>;
        for (final t in tables.keys) {
          final rows = (tables[t] as List).cast<Map<String, dynamic>>();
          meta[t] = {'rows': rows.length, 'sha256': BackupService.checksum(rows)};
        }
      }
      return BackupContainer.seal(payload: utf8.encode(jsonEncode(payload)), passphrase: pass, kdf: fastKdf);
    }

    test('checksum mismatch', () async {
      final f = await resealed((pl) => ((pl['tables'] as Map)['accounts'] as List).first['name'] = 'Hacked',
          fixChecksums: false);
      await expectFailure(BackupService.prepareRestore(f, pass), 'backup_checksum');
    });

    test('split total ≠ amount is caught by integrity checks', () async {
      final f = await resealed((pl) {
        final tx = ((pl['tables'] as Map)['transactions'] as List).cast<Map>();
        tx.firstWhere((t) => t['type'] == 'expense' && t['status'] == 'posted')['amount_minor'] = 1;
      });
      await expectFailure(BackupService.prepareRestore(f, pass), 'backup_integrity');
    });

    test('dangling foreign keys are caught', () async {
      final f = await resealed((pl) => ((pl['tables'] as Map)['accounts'] as List).removeAt(0));
      await expectFailure(BackupService.prepareRestore(f, pass), 'backup_integrity');
    });

    test('unknown columns (SQL injection via keys) are refused', () async {
      final f = await resealed(
          (pl) => ((pl['tables'] as Map)['accounts'] as List).first['name") VALUES (1); DROP TABLE accounts; --'] = 'x');
      await expectFailure(BackupService.prepareRestore(f, pass), 'backup_payload');
    });

    for (final version in [1, 2]) {
      test('backups from schema v$version still restore (newer tables empty)', () async {
        final f = await resealed((pl) {
          (pl['manifest'] as Map)['schema_version'] = version;
          for (final e in AppDatabase.tablesAddedIn.entries) {
            if (e.value <= version) continue;
            (pl['tables'] as Map).remove(e.key);
            ((pl['manifest'] as Map)['tables'] as Map).remove(e.key);
          }
        });
        final plan = await BackupService.prepareRestore(f, pass);
        expect(plan.schemaVersion, version);
        expect(plan.transactionCount, 4);
        expect(plan.rowCounts['goals'], 0);
        if (version == 1) expect(plan.rowCounts['character_preferences'], 0);
      });
    }

    test('backups from a newer schema are refused', () async {
      final f = await resealed((pl) => (pl['manifest'] as Map)['schema_version'] = 99);
      await expectFailure(BackupService.prepareRestore(f, pass), 'backup_newer');
    });
  });

  test('weak passphrases are refused at backup time', () async {
    await expectLater(BackupService(source, kdf: fastKdf).createBackup('pendek'),
        throwsA(isA<BackupFailure>().having((e) => e.code, 'code', 'passphrase_weak')));
  });

  test('default KDF meets the OWASP Argon2id minimum', () {
    expect(BackupContainer.defaultKdf.memoryKib, greaterThanOrEqualTo(19456));
    expect(BackupContainer.defaultKdf.iterations, greaterThanOrEqualTo(2));
  });

  test('recovery quarantines the unreadable database instead of deleting it', () async {
    final dir = Directory.systemTemp.createTempSync('aegis_q_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(p.join(dir.path, databaseFileName)).writeAsStringSync('old data');
    File(p.join(dir.path, '$databaseFileName-wal')).writeAsStringSync('wal');
    final moved = await quarantineDatabase(directory: dir, nowUtc: DateTime.utc(2026, 11, 29, 1, 2, 3));
    expect(moved, startsWith('$databaseFileName.unreadable-20261129010203'));
    expect(File(p.join(dir.path, databaseFileName)).existsSync(), isFalse);
    expect(File(p.join(dir.path, moved!)).readAsStringSync(), 'old data');
    expect(File(p.join(dir.path, '$moved-wal')).existsSync(), isTrue);
  });
}
