import 'dart:math';

import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/core/events/outbox_dispatcher.dart';
import 'package:aegis_ledger/core/time/report_period.dart';
import 'package:aegis_ledger/core/time/time_zones.dart';
import 'package:aegis_ledger/features/accounts/domain/account.dart';
import 'package:aegis_ledger/features/backup_restore/data/backup_service.dart';
import 'package:aegis_ledger/features/budgets/application/budget_service.dart';
import 'package:aegis_ledger/features/budgets/data/budget_repository.dart';
import 'package:aegis_ledger/features/budgets/domain/budget.dart';
import 'package:aegis_ledger/features/gamification/application/gamification_service.dart';
import 'package:aegis_ledger/features/goals/application/goal_service.dart';
import 'package:aegis_ledger/features/goals/domain/goal.dart';
import 'package:aegis_ledger/features/ledger/application/ledger_service.dart';
import 'package:aegis_ledger/features/ledger/data/drift_ledger_store.dart';
import 'package:aegis_ledger/features/ledger/data/ledger_queries.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const tz = 'Asia/Jakarta';

/// Performance budget check on a large ledger (TDD §13: "wajib diukur").
/// 20 000 transactions over two years, all M3 consumers active. Limits are
/// generous (CI machines vary); the printed numbers are what matters.
void main() {
  test('large ledger: hot paths stay fast', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = TimeZones.fromWallClock(tz, 2026, 11, 30, 12);
    DateTime clock() => now;
    final store = DriftLedgerStore(db);
    final ledger = LedgerService(store: store, clock: clock);
    final wallet = await ledger.createAccount(name: 'Dompet', type: AccountType.cash, openingBalanceMinor: 100000000);
    final bank = await ledger.createAccount(name: 'BCA', type: AccountType.bank);

    // ---- seed 20k rows directly (fast), spread over 730 days
    final rnd = Random(42);
    const cats = ['sys.exp.food', 'sys.exp.groceries', 'sys.exp.transport', 'sys.exp.games', 'sys.exp.bills'];
    final seed = Stopwatch()..start();
    await db.transaction(() async {
      await db.batch((b) {
        for (var i = 0; i < 20000; i++) {
          final at = now.subtract(Duration(minutes: rnd.nextInt(730 * 24 * 60))).millisecondsSinceEpoch;
          final income = i % 15 == 0;
          final amount = 1000 + rnd.nextInt(200000);
          b.customStatement(
            'INSERT INTO transactions (id, type, status, amount_minor, currency_code, account_id, occurred_at_utc, '
            'timezone_id, merchant, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
            ['t$i', income ? 'income' : 'expense', 'posted', amount, 'IDR', i.isEven ? wallet.id : bank.id, at, tz,
              'Toko ${i % 300}', at],
          );
          b.customStatement('INSERT INTO transaction_splits (id, transaction_id, category_id, amount_minor) VALUES (?, ?, ?, ?)',
              ['s$i', 't$i', income ? 'sys.inc.salary' : cats[i % cats.length], amount]);
          if (i % 7 == 0) b.customStatement("INSERT INTO transaction_tags (transaction_id, tag) VALUES (?, 'needs')", ['t$i']);
        }
      });
    });
    seed.stop();

    final budgets = BudgetService(db, clock: clock);
    for (final c in cats) {
      await budgets.create(categoryId: c, periodKind: BudgetPeriodKind.month, limitMinor: 2000000);
    }
    final goals = GoalService(db, clock: clock);
    await goals.create(name: 'Dana darurat', targetMinor: 50000000, autoRule: const AutoAllocationRule(percent: 10));
    final game = GamificationService(db, timezone: () async => tz, clock: clock);
    final dispatcher = OutboxDispatcher(
      store: store,
      consumers: [BudgetMonitor(db, clock: clock), GoalAutoAllocator(db, goals), game],
      clock: clock,
    );
    await dispatcher.drain(); // first run evaluates closed periods/achievements

    final results = <String, int>{};
    Future<void> measure(String name, Future<void> Function() op, {int runs = 5}) async {
      final times = <int>[];
      for (var i = 0; i < runs; i++) {
        final sw = Stopwatch()..start();
        await op();
        times.add(sw.elapsedMicroseconds);
      }
      times.sort();
      // Streams may serve a cached value on repeats: report the worst
      // (cold) run for reads, the median for the write path.
      results[name] = name.startsWith('post') ? times[times.length ~/ 2] : times.last;
    }

    var n = 0;
    await measure('post expense + all consumers', () async {
      await ledger.post(TransactionDraft.simple(
        type: TransactionType.expense,
        amountMinor: 15000,
        currencyCode: 'IDR',
        accountId: wallet.id,
        categoryId: cats[n++ % cats.length],
        occurredAtUtc: now,
        timezoneId: tz,
      ));
      await dispatcher.drain();
    }, runs: 9);
    final q = LedgerQueries(db);
    final month = ReportPeriod.monthOf(now, tz);
    await measure('account balances', () => q.watchAccountBalances().first);
    await measure('month cash flow', () => q.watchCashFlow(month).first);
    await measure('category totals (month)', () => q.watchCategoryTotals(month, TransactionType.expense).first);
    await measure('category totals (year)',
        () => q.watchCategoryTotals(ReportPeriod.year(2026, tz), TransactionType.expense).first);
    await measure('transactions first page', () => q.page(const TransactionFilter()));
    await measure('search page', () => q.page(const TransactionFilter(search: 'toko 12')));
    await measure('budget usage (5 budgets)', () => BudgetRepository(db).watchUsage(now, tz).first);
    await measure('gamification stats', () => game.repository.stats());
    await measure('period close + achievements (tick)', game.tick);
    int? backupBytes;
    await measure('encrypted backup (Argon2id default)', () async {
      backupBytes = (await BackupService(db).createBackup('passphrase-123')).length;
    }, runs: 1);

    final rows = await db.customSelect('SELECT COUNT(*) AS c FROM transactions', variables: <Variable>[]).getSingle();
    // ignore: avoid_print
    print('seeded ${rows.read<int>('c')} transactions in ${seed.elapsedMilliseconds} ms; backup ${(backupBytes! / 1024).round()} KiB');
    for (final e in results.entries) {
      // ignore: avoid_print
      print('${e.key.padRight(40)} ${(e.value / 1000).toStringAsFixed(1).padLeft(8)} ms');
    }

    expect(results['post expense + all consumers']!, lessThan(250000));
    expect(results['account balances']!, lessThan(150000));
    expect(results['transactions first page']!, lessThan(100000));
    expect(results['budget usage (5 budgets)']!, lessThan(150000));
    expect(results['gamification stats']!, lessThan(150000));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
