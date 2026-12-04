import 'dart:math';

import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/core/errors/failures.dart';
import 'package:aegis_ledger/core/events/domain_event.dart';
import 'package:aegis_ledger/core/events/outbox_dispatcher.dart';
import 'package:aegis_ledger/core/time/report_period.dart';
import 'package:aegis_ledger/core/time/time_zones.dart';
import 'package:aegis_ledger/features/accounts/domain/account.dart';
import 'package:aegis_ledger/features/categories/domain/category.dart';
import 'package:aegis_ledger/features/ledger/application/ledger_service.dart';
import 'package:aegis_ledger/features/ledger/data/drift_ledger_store.dart';
import 'package:aegis_ledger/features/ledger/data/ledger_queries.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_math.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const tz = 'Asia/Jakarta';

/// Store that fails while appending outbox events, to prove atomicity.
class _FailingEventStore extends DriftLedgerStore {
  _FailingEventStore(super.db);
  @override
  Future<void> appendEvent(DomainEvent event) async => throw StateError('disk full');
}

class _RecordingConsumer implements EventConsumer {
  final seen = <String>[];
  @override
  String get consumerId => 'recorder';
  @override
  bool accepts(String eventType) => true;
  @override
  Future<void> handle(DomainEvent event) async {
    // Idempotent by event id, as required of every consumer.
    if (!seen.contains(event.id)) seen.add(event.id);
  }
}

void main() {
  late AppDatabase db;
  late DriftLedgerStore store;
  late LedgerQueries queries;
  late LedgerService svc;
  late Account wallet;
  late Account bank;
  final at = TimeZones.fromWallClock(tz, 2026, 11, 15, 12);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    store = DriftLedgerStore(db);
    queries = LedgerQueries(db);
    svc = LedgerService(store: store);
    wallet = await svc.createAccount(name: 'Dompet', type: AccountType.cash, openingBalanceMinor: 100000);
    bank = await svc.createAccount(name: 'BCA', type: AccountType.bank);
  });

  tearDown(() => db.close());

  Future<int> balance(Account a) => queries.balanceOf(a.id);

  Future<LedgerEntry> expense(int amount, {String category = 'sys.exp.food', Account? from, DateTime? when}) =>
      svc.post(TransactionDraft.simple(
        type: TransactionType.expense,
        amountMinor: amount,
        currencyCode: 'IDR',
        accountId: (from ?? wallet).id,
        categoryId: category,
        occurredAtUtc: when ?? at,
        timezoneId: tz,
      ));

  Future<LedgerEntry> income(int amount, {Account? to, DateTime? when}) => svc.post(TransactionDraft.simple(
        type: TransactionType.income,
        amountMinor: amount,
        currencyCode: 'IDR',
        accountId: (to ?? wallet).id,
        categoryId: 'sys.inc.salary',
        occurredAtUtc: when ?? at,
        timezoneId: tz,
      ));

  Future<LedgerEntry> transfer(int amount, Account from, Account to, {DateTime? when}) => svc.post(TransactionDraft(
        type: TransactionType.transfer,
        amountMinor: amount,
        currencyCode: 'IDR',
        accountId: from.id,
        counterAccountId: to.id,
        occurredAtUtc: when ?? at,
        timezoneId: tz,
      ));

  group('schema', () {
    test('seeds system categories on create', () async {
      final cats = await queries.watchCategories().first;
      expect(cats.where((c) => c.isSystem).length, DefaultCategories.all.length);
      expect(cats.firstWhere((c) => c.id == 'sys.exp.games').parentId, 'sys.exp.entertainment');
    });

    test('foreign keys are enforced', () async {
      final r = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(r.data.values.first, 1);
    });

    test('DB CHECK constraints reject invalid rows even if app code is bypassed', () async {
      Future<void> raw(String type, int amount, String? counter) => db.customStatement(
            'INSERT INTO transactions (id, type, status, amount_minor, currency_code, account_id, '
            'counter_account_id, occurred_at_utc, timezone_id, created_at) '
            "VALUES (?, ?, 'posted', ?, 'IDR', ?, ?, 0, 'UTC', 0)",
            ['x${Random().nextInt(1 << 30)}', type, amount, wallet.id, counter],
          );
      await expectLater(raw('expense', 0, null), throwsA(anything)); // amount > 0
      await expectLater(raw('expense', 10, bank.id), throwsA(anything)); // no counter on expense
      await expectLater(raw('transfer', 10, null), throwsA(anything)); // transfer needs counter
      await expectLater(raw('transfer', 10, wallet.id), throwsA(anything)); // not to itself
    });
  });

  group('acceptance (TDD §14.3)', () {
    test('1. income increases the wallet balance by the amount', () async {
      await income(5000000);
      expect(await balance(wallet), 100000 + 5000000);
    });

    test('2. expense decreases the balance and flows to the right category', () async {
      await expense(25000, category: 'sys.exp.transport');
      expect(await balance(wallet), 75000);
      final totals = await queries.watchCategoryTotals(ReportPeriod.month(2026, 11, tz), TransactionType.expense).first;
      expect(totals.single.categoryId, 'sys.exp.transport');
      expect(totals.single.totalMinor, 25000);
    });

    test('3. transfer moves money without touching income/expense reports', () async {
      await income(1000000);
      await transfer(400000, wallet, bank);
      expect(await balance(wallet), 100000 + 1000000 - 400000);
      expect(await balance(bank), 400000);
      final cf = await queries.watchCashFlow(ReportPeriod.month(2026, 11, tz)).first;
      expect(cf.incomeMinor, 1000000);
      expect(cf.expenseMinor, 0);
    });

    test('4. split totals always equal the header amount', () async {
      await expectLater(
        svc.post(TransactionDraft(
          type: TransactionType.expense,
          amountMinor: 30000,
          currencyCode: 'IDR',
          accountId: wallet.id,
          occurredAtUtc: at,
          timezoneId: tz,
          splits: const [
            SplitLine(categoryId: 'sys.exp.food', amountMinor: 20000),
            SplitLine(categoryId: 'sys.exp.transport', amountMinor: 5000),
          ],
        )),
        throwsA(isA<ValidationFailure>().having((f) => f.has('split_total_mismatch'), 'mismatch', isTrue)),
      );
      final ok = await svc.post(TransactionDraft(
        type: TransactionType.expense,
        amountMinor: 30000,
        currencyCode: 'IDR',
        accountId: wallet.id,
        occurredAtUtc: at,
        timezoneId: tz,
        splits: const [
          SplitLine(categoryId: 'sys.exp.food', amountMinor: 20000),
          SplitLine(categoryId: 'sys.exp.transport', amountMinor: 10000),
        ],
      ));
      final rows = await db.customSelect(
          'SELECT t.amount_minor AS a, SUM(s.amount_minor) AS s FROM transactions t '
          'JOIN transaction_splits s ON s.transaction_id = t.id GROUP BY t.id').get();
      for (final r in rows) {
        expect(r.read<int>('a'), r.read<int>('s'));
      }
      expect((await store.findTransaction(ok.id))!.splits.length, 2);
    });

    test('5. a failing side-effect consumer cannot undo a transaction', () async {
      final failing = _ThrowingConsumer();
      final dispatcher = OutboxDispatcher(store: store, consumers: [failing]);
      final s = LedgerService(store: store, onCommitted: () => dispatcher.drain());
      await s.post(TransactionDraft.simple(
        type: TransactionType.expense,
        amountMinor: 10000,
        currencyCode: 'IDR',
        accountId: wallet.id,
        categoryId: 'sys.exp.food',
        occurredAtUtc: at,
        timezoneId: tz,
      ));
      await dispatcher.drain();
      expect(await balance(wallet), 90000);
      final ev = await db.select(db.domainEvents).getSingle();
      expect(ev.processedAt, isNull);
      expect(ev.attempts, greaterThanOrEqualTo(1));
    });
  });

  group('atomicity & outbox', () {
    test('failure while writing the outbox rolls back the whole transaction', () async {
      final s = LedgerService(store: _FailingEventStore(db));
      await expectLater(
        s.post(TransactionDraft.simple(
          type: TransactionType.expense,
          amountMinor: 5000,
          currencyCode: 'IDR',
          accountId: wallet.id,
          categoryId: 'sys.exp.food',
          occurredAtUtc: at,
          timezoneId: tz,
          tags: const ['impulsive'],
        )),
        throwsA(isA<StateError>()),
      );
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await db.select(db.transactionSplits).get(), isEmpty);
      expect(await db.select(db.transactionTags).get(), isEmpty);
      expect(await balance(wallet), 100000);
    });

    test('validation failure writes nothing', () async {
      await expectLater(expense(0), throwsA(isA<ValidationFailure>()));
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await db.select(db.domainEvents).get(), isEmpty);
    });

    test('each command writes exactly one event with a minimal payload', () async {
      final e = await expense(12345);
      final ev = await db.select(db.domainEvents).getSingle();
      expect(ev.eventType, EventTypes.expensePosted);
      expect(ev.payloadJson, contains(e.id));
      expect(ev.payloadJson, isNot(contains('12345')), reason: 'amounts are not shared with consumers');
    });

    test('events left by a "crash" are delivered on the next startup drain, once', () async {
      await expense(1000);
      await income(2000);
      // Simulated restart: a fresh dispatcher over the same database.
      final c = _RecordingConsumer();
      final d = OutboxDispatcher(store: DriftLedgerStore(db), consumers: [c]);
      expect(await d.drain(), 2);
      expect(await d.drain(), 0);
      expect(c.seen.length, 2);
      final pending = await store.pending(limit: 10, maxAttempts: 5);
      expect(pending, isEmpty);
    });
  });

  group('void / audit', () {
    test('voiding keeps the row but removes it from balances and reports', () async {
      final e = await expense(30000);
      await svc.voidTransaction(e.id);
      expect(await balance(wallet), 100000);
      final row = await store.findTransaction(e.id);
      expect(row!.status, TransactionStatus.voided);
      expect(row.voidedAtUtc, isNotNull);
      final cf = await queries.watchCashFlow(ReportPeriod.month(2026, 11, tz)).first;
      expect(cf.expenseMinor, 0);
      await expectLater(svc.voidTransaction(e.id), throwsA(isA<ConflictFailure>()));
    });

    test('opening balance is locked once transactions exist', () async {
      await svc.setOpeningBalance(bank.id, 500);
      expect(await balance(bank), 500);
      await transfer(100, wallet, bank);
      await expectLater(svc.setOpeningBalance(bank.id, 0), throwsA(isA<ConflictFailure>()));
    });

    test('archived accounts reject new transactions but keep history', () async {
      await expense(1000);
      await svc.setAccountArchived(wallet.id, true);
      await expectLater(expense(1000), throwsA(isA<ValidationFailure>()));
      expect(await balance(wallet), 99000);
    });
  });

  group('reports & paging', () {
    test('period boundaries follow the user time zone', () async {
      await expense(111, when: TimeZones.fromWallClock(tz, 2026, 11, 30, 23, 59));
      await expense(222, when: TimeZones.fromWallClock(tz, 2026, 12, 1, 0, 0));
      final nov = await queries.watchCashFlow(ReportPeriod.month(2026, 11, tz)).first;
      final dec = await queries.watchCashFlow(ReportPeriod.month(2026, 12, tz)).first;
      expect(nov.expenseMinor, 111);
      expect(dec.expenseMinor, 222);
    });

    test('keyset pagination returns every row exactly once, newest first', () async {
      for (var i = 0; i < 120; i++) {
        // Several rows share a timestamp to exercise the id tie-breaker.
        await expense(100 + i, when: at.add(Duration(minutes: i ~/ 3)));
      }
      final seen = <String>[];
      PageCursor? cursor;
      var pages = 0;
      do {
        final p = await queries.page(const TransactionFilter(), after: cursor);
        expect(p.entries.length, lessThanOrEqualTo(LedgerQueries.pageSize));
        seen.addAll(p.entries.map((e) => e.id));
        cursor = p.next;
        pages++;
      } while (cursor != null);
      expect(pages, 3);
      expect(seen.length, 120);
      expect(seen.toSet().length, 120);
    });

    test('filters: account, type, search, category (incl. parent roll-up)', () async {
      await svc.post(TransactionDraft.simple(
        type: TransactionType.expense,
        amountMinor: 50000,
        currencyCode: 'IDR',
        accountId: wallet.id,
        categoryId: 'sys.exp.games',
        occurredAtUtc: at,
        timezoneId: tz,
        merchant: 'Toko Game Nusantara',
      ));
      await income(10, to: bank);
      await transfer(5, wallet, bank);

      Future<int> count(TransactionFilter f) async => (await queries.page(f)).entries.length;
      expect(await count(TransactionFilter(accountId: bank.id)), 2);
      expect(await count(const TransactionFilter(type: TransactionType.transfer)), 1);
      expect(await count(const TransactionFilter(search: 'nusantara')), 1);
      expect(await count(const TransactionFilter(categoryId: 'sys.exp.entertainment')), 1);
    });

    test('balance streams react to new transactions', () async {
      final stream = queries.watchAccountBalances();
      final first = await stream.first;
      expect(first.firstWhere((b) => b.account.id == wallet.id).balanceMinor, 100000);
      final next = stream.skip(1).first;
      await expense(1);
      expect((await next).firstWhere((b) => b.account.id == wallet.id).balanceMinor, 99999);
    });
  });

  test('property: SQL balances always equal the LedgerMath specification', () async {
    final rnd = Random(42);
    final accounts = [wallet, bank, await svc.createAccount(name: 'GoPay', type: AccountType.eWallet, openingBalanceMinor: 7)];
    final posted = <String>[];
    for (var i = 0; i < 300; i++) {
      final a = accounts[rnd.nextInt(accounts.length)];
      final amount = 1 + rnd.nextInt(1000000);
      final when = at.add(Duration(hours: rnd.nextInt(24 * 60)));
      switch (rnd.nextInt(4)) {
        case 0:
          posted.add((await income(amount, to: a, when: when)).id);
        case 1:
          posted.add((await expense(amount, from: a, when: when)).id);
        case 2:
          final b = accounts.where((x) => x.id != a.id).toList()[rnd.nextInt(2)];
          posted.add((await transfer(amount, a, b, when: when)).id);
        default:
          if (posted.isNotEmpty) {
            final id = posted.removeAt(rnd.nextInt(posted.length));
            await svc.voidTransaction(id);
          }
      }
    }
    final all = await queries.all(const TransactionFilter());
    var totalOpening = 0;
    var totalBalance = 0;
    for (final a in accounts) {
      final expected = LedgerMath.balanceOf(a.id, a.openingBalanceMinor, all);
      expect(await balance(a), expected, reason: 'balance drift on ${a.name}');
      totalOpening += a.openingBalanceMinor;
      totalBalance += expected;
    }
    // Transfers conserve money: Δ(total balance) == net cash flow.
    expect(totalBalance - totalOpening, LedgerMath.cashFlow(all).netMinor);
  });
}

class _ThrowingConsumer implements EventConsumer {
  @override
  String get consumerId => 'throwing';
  @override
  bool accepts(String eventType) => true;
  @override
  Future<void> handle(DomainEvent event) async => throw StateError('audio engine crashed');
}
