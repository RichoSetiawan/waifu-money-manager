import 'dart:convert';
import 'dart:io';

import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/core/errors/failures.dart';
import 'package:aegis_ledger/core/events/domain_event.dart';
import 'package:aegis_ledger/core/events/outbox_dispatcher.dart';
import 'package:aegis_ledger/core/time/time_zones.dart';
import 'package:aegis_ledger/features/accounts/domain/account.dart';
import 'package:aegis_ledger/features/backup_restore/data/backup_service.dart';
import 'package:aegis_ledger/features/backup_restore/domain/backup_container.dart';
import 'package:aegis_ledger/features/budgets/application/budget_service.dart';
import 'package:aegis_ledger/features/budgets/domain/budget.dart';
import 'package:aegis_ledger/features/gamification/application/gamification_service.dart';
import 'package:aegis_ledger/features/gamification/domain/gamification_rules.dart';
import 'package:aegis_ledger/features/goals/application/goal_service.dart';
import 'package:aegis_ledger/features/goals/domain/goal.dart';
import 'package:aegis_ledger/features/ledger/application/ledger_service.dart';
import 'package:aegis_ledger/features/ledger/data/drift_ledger_store.dart';
import 'package:aegis_ledger/features/ledger/data/ledger_queries.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const tz = 'Asia/Jakarta';

/// Records every event delivered by the dispatcher (after the real
/// consumers), so tests can assert on follow-up events.
class _Recorder implements EventConsumer {
  final events = <DomainEvent>[];
  @override
  String get consumerId => 'recorder';
  @override
  bool accepts(String eventType) => true;
  @override
  Future<void> handle(DomainEvent event) async => events.add(event);
  List<DomainEvent> of(String type) => events.where((e) => e.type == type).toList();
}

class _World {
  _World(this.db) {
    store = DriftLedgerStore(db);
    goals = GoalService(db, clock: clock);
    budgets = BudgetService(db, clock: clock);
    game = GamificationService(db, timezone: () async => tz, clock: clock);
    dispatcher = OutboxDispatcher(
      store: store,
      consumers: [BudgetMonitor(db, clock: clock), GoalAutoAllocator(db, goals), game, recorder],
      clock: clock,
    );
    ledger = LedgerService(store: store, clock: clock);
  }

  final AppDatabase db;
  late final DriftLedgerStore store;
  late final LedgerService ledger;
  late final GoalService goals;
  late final BudgetService budgets;
  late final GamificationService game;
  late final OutboxDispatcher dispatcher;
  final recorder = _Recorder();
  DateTime now = TimeZones.fromWallClock(tz, 2026, 11, 10, 12);
  DateTime clock() => now;

  Future<LedgerEntry> expense(Account a, int amount, {String cat = 'sys.exp.food', DateTime? at, List<String> tags = const []}) async {
    final e = await ledger.post(TransactionDraft.simple(
      type: TransactionType.expense,
      amountMinor: amount,
      currencyCode: 'IDR',
      accountId: a.id,
      categoryId: cat,
      occurredAtUtc: at ?? now,
      timezoneId: tz,
      tags: tags,
    ));
    await dispatcher.drain();
    return e;
  }

  Future<LedgerEntry> income(Account a, int amount) async {
    final e = await ledger.post(TransactionDraft.simple(
      type: TransactionType.income,
      amountMinor: amount,
      currencyCode: 'IDR',
      accountId: a.id,
      categoryId: 'sys.inc.salary',
      occurredAtUtc: now,
      timezoneId: tz,
    ));
    await dispatcher.drain();
    return e;
  }

  Future<int> xp() => game.repository.totalXp();
}

void main() {
  late AppDatabase db;
  late _World w;
  late Account wallet;
  late Account bank;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    w = _World(db);
    wallet = await w.ledger.createAccount(name: 'Dompet', type: AccountType.cash, openingBalanceMinor: 5000000);
    bank = await w.ledger.createAccount(name: 'BCA', type: AccountType.bank);
  });
  tearDown(() => db.close());

  // ------------------------------------------------------------------ pure

  group('pure policies', () {
    test('budget thresholds: normalisation and crossing', () {
      expect(BudgetPolicy.normalizeThresholds([100, 80, 80, 90]), [80, 90, 100]);
      expect(BudgetPolicy.normalizeThresholds([0]), isNull);
      expect(BudgetPolicy.normalizeThresholds([]), isNull);
      expect(BudgetPolicy.percentUsed(799, 1000), 79);
      expect(BudgetPolicy.newlyCrossed(950, 1000, [80, 90, 100], {}), [80, 90]);
      expect(BudgetPolicy.newlyCrossed(950, 1000, [80, 90, 100], {80, 90}), isEmpty);
      expect(BudgetPolicy.newlyCrossed(1200, 1000, [80, 90, 100], {80}), [90, 100]);
    });

    test('auto-allocation: percent, cap, remaining, account filter, priority, never above income', () {
      GoalProgress g(String id, {int target = 1000000, int allocated = 0, int pending = 0, int priority = 0, required AutoAllocationRule rule}) =>
          GoalProgress(
            goal: Goal(
              id: id,
              name: id,
              targetMinor: target,
              currencyCode: 'IDR',
              status: GoalStatus.active,
              iconKey: 'savings',
              priority: priority,
              createdAtUtc: DateTime.utc(2026),
              autoRule: rule,
            ),
            allocatedMinor: allocated,
            pendingMinor: pending,
          );
      final plan = AutoAllocationPolicy.plan(
        incomeMinor: 1000000,
        incomeAccountId: 'bank',
        currencyCode: 'IDR',
        goals: [
          g('b', priority: 1, rule: const AutoAllocationRule(percent: 80)),
          g('a', priority: 0, rule: const AutoAllocationRule(percent: 50, capMinor: 300000)),
          g('other-account', rule: const AutoAllocationRule(percent: 10, accountId: 'wallet')),
          g('almost', target: 100, allocated: 90, priority: 2, rule: const AutoAllocationRule(percent: 50)),
        ],
      );
      expect({for (final p in plan) p.goalId: p.amountMinor}, {'a': 300000, 'b': 700000});
      expect(plan.fold(0, (s, p) => s + p.amountMinor), lessThanOrEqualTo(1000000));

      final capped = AutoAllocationPolicy.plan(
        incomeMinor: 1000000,
        incomeAccountId: 'x',
        currencyCode: 'IDR',
        goals: [g('almost', target: 100, allocated: 60, pending: 30, rule: const AutoAllocationRule(percent: 50))],
      );
      expect(capped.single.amountMinor, 10); // remaining minus pending
    });

    test('streak: today does not break, freezes cover a missed day, best is kept', () {
      expect(StreakPolicy.compute({}, 100).current, 0);
      expect(StreakPolicy.compute({98, 99}, 100).current, 2); // today not logged yet
      expect(StreakPolicy.compute({97, 98}, 100).current, 0); // yesterday missed, no freeze
      // 7 days earn a freeze that covers day 108.
      final s = StreakPolicy.compute({for (var d = 101; d <= 107; d++) d, 109, 110}, 110);
      expect(s.current, 9);
      expect(s.freezes, 0);
      expect(s.runStartDay, 101);
      // Two missed days exhaust one token and break the streak.
      final broken = StreakPolicy.compute({for (var d = 101; d <= 107; d++) d, 110}, 110);
      expect(broken.current, 1);
      expect(broken.best, 7);
      expect(StreakPolicy.dayKey(StreakPolicy.parseDayKey('2026-11-30')), '2026-11-30');
      expect(StreakPolicy.bestConsecutive([2026 * 12 + 11, 2026 * 12 + 12, 2027 * 12 + 1, 2027 * 12 + 3]), 3);
    });

    test('levels grow progressively', () {
      expect(LevelPolicy.of(0).level, 1);
      expect(LevelPolicy.of(99).level, 1);
      expect(LevelPolicy.of(100).level, 2);
      expect(LevelPolicy.of(250).level, 3);
      expect(LevelPolicy.of(250).xpIntoLevel, 0);
      expect(LevelPolicy.of(-50).level, 1);
    });
  });

  // --------------------------------------------------------------- budgets

  group('budgets', () {
    test('warns once per threshold per period, including subcategories; transfers never count', () async {
      await w.budgets.create(categoryId: 'sys.exp.entertainment', periodKind: BudgetPeriodKind.month, limitMinor: 100000);
      await w.dispatcher.drain();

      await w.expense(wallet, 50000, cat: 'sys.exp.entertainment');
      expect(w.recorder.of(EventTypes.budgetThresholdCrossed), isEmpty);

      await w.expense(wallet, 35000, cat: 'sys.exp.games'); // subcategory → 85%
      final warn = w.recorder.of(EventTypes.budgetThresholdCrossed);
      expect(warn, hasLength(1));
      expect(warn.single.payload['threshold'], 80);

      await w.ledger.post(TransactionDraft(
        type: TransactionType.transfer,
        amountMinor: 999999,
        currencyCode: 'IDR',
        accountId: wallet.id,
        counterAccountId: bank.id,
        occurredAtUtc: w.now,
        timezoneId: tz,
      ));
      await w.dispatcher.drain();
      await w.expense(wallet, 1000, cat: 'sys.exp.games'); // 86%: nothing new
      expect(w.recorder.of(EventTypes.budgetThresholdCrossed), hasLength(1));

      await w.expense(wallet, 40000, cat: 'sys.exp.entertainment'); // 126%: 90 and 100 at once → ONE event (highest)
      final all = w.recorder.of(EventTypes.budgetThresholdCrossed);
      expect(all, hasLength(2));
      expect(all.last.payload['threshold'], 100);
      expect((await db.select(db.budgetAlerts).get()).map((a) => a.threshold).toSet(), {80, 90, 100});

      // Re-delivering the same expense event is a no-op (idempotent).
      final again = w.recorder.of(EventTypes.expensePosted).last;
      await BudgetMonitor(db, clock: w.clock).handle(again);
      expect((await db.select(db.domainEvents).get()).where((e) => e.eventType == EventTypes.budgetThresholdCrossed),
          hasLength(2));
    });

    test('a new period starts fresh; back-dated expenses do not warn about the past', () async {
      await w.budgets.create(categoryId: 'sys.exp.food', periodKind: BudgetPeriodKind.week, limitMinor: 10000);
      await w.dispatcher.drain();
      await w.expense(wallet, 9000);
      expect(w.recorder.of(EventTypes.budgetThresholdCrossed), hasLength(1));

      w.now = w.now.add(const Duration(days: 7));
      await w.expense(wallet, 20000, at: w.now.subtract(const Duration(days: 7))); // last week
      expect(w.recorder.of(EventTypes.budgetThresholdCrossed), hasLength(1));
      await w.expense(wallet, 8500);
      expect(w.recorder.of(EventTypes.budgetThresholdCrossed), hasLength(2));
    });

    test('validation: expense categories only, one per category & period, positive limit', () async {
      await expectLater(
          w.budgets.create(categoryId: 'sys.inc.salary', periodKind: BudgetPeriodKind.month, limitMinor: 1),
          throwsA(isA<ValidationFailure>()));
      await expectLater(w.budgets.create(categoryId: 'sys.exp.food', periodKind: BudgetPeriodKind.month, limitMinor: 0),
          throwsA(isA<ValidationFailure>()));
      await w.budgets.create(categoryId: 'sys.exp.food', periodKind: BudgetPeriodKind.month, limitMinor: 5);
      await expectLater(w.budgets.create(categoryId: 'sys.exp.food', periodKind: BudgetPeriodKind.month, limitMinor: 5),
          throwsA(isA<ConflictFailure>()));
    });
  });

  // ----------------------------------------------------------------- goals

  group('goals', () {
    test('contributions are virtual: balances never change; completion fires once', () async {
      final queries = LedgerQueries(db);
      final before = await queries.balanceOf(wallet.id);
      final g = await w.goals.create(name: 'Laptop', targetMinor: 1000000);
      await w.goals.contribute(g.id, 600000);
      await w.goals.contribute(g.id, 400000);
      await w.dispatcher.drain();
      expect(await queries.balanceOf(wallet.id), before);
      expect(w.recorder.of(EventTypes.goalCompleted), hasLength(1));

      await expectLater(w.goals.contribute(g.id, -2000000), throwsA(isA<ConflictFailure>()));
      await w.goals.contribute(g.id, -500000);
      await w.goals.contribute(g.id, 500000); // reaches the target again
      await w.dispatcher.drain();
      expect(w.recorder.of(EventTypes.goalCompleted), hasLength(1), reason: 'completion is a one-time milestone');
      expect((await w.goals.repository.find(g.id))!.completedAtUtc, isNotNull);
    });

    test('auto-allocation from income: confirm-mode proposes, auto-mode allocates, void reverses', () async {
      final propose = await w.goals.create(
          name: 'Dana darurat', targetMinor: 10000000, autoRule: const AutoAllocationRule(percent: 10));
      final auto = await w.goals.create(
        name: 'Liburan',
        targetMinor: 10000000,
        priority: 1,
        autoRule: AutoAllocationRule(percent: 20, capMinor: 150000, accountId: bank.id, requireConfirmation: false),
      );
      final salary = await w.income(bank, 1000000);

      final rows = await db.select(db.goalContributions).get();
      final byGoal = {for (final r in rows) r.goalId: r};
      expect(byGoal[propose.id]!.amountMinor, 100000);
      expect(byGoal[propose.id]!.status, 'pending');
      expect(byGoal[auto.id]!.amountMinor, 150000); // capped
      expect(byGoal[auto.id]!.status, 'confirmed');

      // Income into another account does not match the account filter.
      await w.income(wallet, 1000000);
      expect((await db.select(db.goalContributions).get()).where((r) => r.goalId == auto.id), hasLength(1));

      // Replaying the income event cannot double-allocate.
      final ev = w.recorder.of(EventTypes.incomePosted).first;
      await GoalAutoAllocator(db, w.goals).handle(ev);
      expect((await db.select(db.goalContributions).get()).where((r) => r.sourceTransactionId == salary.id),
          hasLength(2));

      await w.goals.confirmProposal(byGoal[propose.id]!.id);
      expect((await w.goals.repository.progressOf(propose.id))!.allocatedMinor, 100000 + 100000 * 0);

      await w.ledger.voidTransaction(salary.id);
      await w.dispatcher.drain();
      final after = await db.select(db.goalContributions).get();
      expect(after.where((r) => r.sourceTransactionId == salary.id).map((r) => r.status).toSet(), {'reversed'});
    });
  });

  // ---------------------------------------------------------- gamification

  group('gamification', () {
    test('XP is behaviour-based: amount never matters, replays never double-award', () async {
      await w.expense(wallet, 1000);
      final afterSmall = await w.xp();
      await w.expense(wallet, 4000000);
      final perEntry = await w.xp() - afterSmall;
      expect(perEntry, XpRules.logEntry.xp, reason: 'same XP for a tiny and a huge expense');

      // first entry: log (5) + daily check-in (10) + achievement "first_entry" (20)
      expect(afterSmall, 5 + 10 + 20);

      final total = await w.xp();
      for (final e in w.recorder.events.toList()) {
        await w.game.handle(e);
      }
      expect(await w.xp(), total);
    });

    test('daily XP cap for logging and reversal on void (anti-farming)', () async {
      for (var i = 0; i < 12; i++) {
        await w.expense(wallet, 100);
      }
      final logs = await (db.select(db.xpEntries)..where((x) => x.ruleId.equals(XpRules.logEntry.id))).get();
      expect(logs, hasLength(XpRules.logEntryDailyCap));

      final before = await w.xp();
      final e = await w.expense(wallet, 100);
      await w.ledger.voidTransaction(e.id); // over the cap: no XP to reverse
      await w.dispatcher.drain();
      expect(await w.xp(), before);

      w.now = w.now.add(const Duration(days: 1));
      final next = await w.expense(wallet, 100);
      final withNew = await w.xp();
      await w.ledger.voidTransaction(next.id);
      await w.dispatcher.drain();
      expect(await w.xp(), withNew - XpRules.logEntry.xp);
    });

    test('streak milestone, no-spend check-in, achievements and level-up events', () async {
      await w.expense(wallet, 100);
      w.now = w.now.add(const Duration(days: 1));
      await w.game.checkInNoSpend();
      await w.dispatcher.drain();
      w.now = w.now.add(const Duration(days: 1));
      await w.expense(wallet, 100);

      final streak = w.recorder.of(EventTypes.dailyLedgerStreakReached);
      expect(streak, hasLength(1));
      expect(streak.single.payload['days'], 3);
      expect(w.recorder.of(EventTypes.achievementUnlocked).map((e) => e.payload['code']), contains('first_entry'));

      // No back-filling: a check-in for another day is ignored.
      await db.into(db.domainEvents).insert(DomainEventsCompanion.insert(
            id: 'manual',
            eventType: EventTypes.dailyCheckIn,
            payloadJson: jsonEncode({'localDate': '2020-01-01', 'timezoneId': tz}),
            createdAt: w.now.millisecondsSinceEpoch,
          ));
      await w.dispatcher.drain();
      expect((await db.select(db.dailyCheckins).get()).map((c) => c.localDate), isNot(contains('2020-01-01')));

      // Enough XP for level 2 → exactly one LevelUp.
      for (var d = 0; d < 6; d++) {
        w.now = w.now.add(const Duration(days: 1));
        await w.expense(wallet, 100);
      }
      expect(w.recorder.of(EventTypes.levelUp).map((e) => e.payload['level']), [2]);
    });

    test('closed periods reward kept budgets and surplus months', () async {
      await w.budgets.create(categoryId: 'sys.exp.food', periodKind: BudgetPeriodKind.month, limitMinor: 100000);
      await w.dispatcher.drain();
      w.now = TimeZones.fromWallClock(tz, 2026, 12, 3, 12);
      await w.income(bank, 2000000); // December
      w.now = TimeZones.fromWallClock(tz, 2027, 1, 2, 12);
      await w.expense(wallet, 20000, cat: 'sys.exp.food');
      w.now = TimeZones.fromWallClock(tz, 2027, 2, 2, 12);
      await w.game.tick();
      await w.dispatcher.drain();

      final kept = await (db.select(db.xpEntries)..where((x) => x.ruleId.equals(XpRules.budgetKept.id))).get();
      expect(kept, hasLength(2), reason: 'December and January (November was partial)');
      final saved = await (db.select(db.xpEntries)..where((x) => x.ruleId.equals(XpRules.monthSaved.id))).get();
      expect(saved.map((x) => x.sourceKey), ['month:2026-12']);
      await w.game.tick();
      expect(await (db.select(db.xpEntries)..where((x) => x.ruleId.equals(XpRules.budgetKept.id))).get(), hasLength(2));
    });

    test('disable and reset never touch the ledger', () async {
      await w.expense(wallet, 100);
      final g = await w.goals.create(name: 'X', targetMinor: 10);
      await w.game.reset();
      expect(await w.xp(), 0);
      expect(await db.select(db.transactions).get(), hasLength(1));
      expect(await w.goals.repository.find(g.id), isNotNull);

      await w.game.setEnabled(false);
      await w.expense(wallet, 100);
      expect(await w.xp(), 0);
      expect(await db.select(db.transactions).get(), hasLength(2));
      final pending = await (db.select(db.domainEvents)..where((e) => e.processedAt.isNull())).get();
      expect(pending, isEmpty, reason: 'events are still consumed while disabled');
    });
  });

  // ----------------------------------------------------- persistence/backup

  test('migration v2 → v3 keeps data and adds M3 tables', () async {
    final raw = sqlite3.openInMemory();
    raw.execute(File('test/fixtures/schema_v2.sql').readAsStringSync());
    raw.execute("INSERT INTO accounts (id, name, type, currency_code, opening_balance_minor, created_at) "
        "VALUES ('a1', 'Dompet', 'cash', 'IDR', 5000, 0)");
    raw.execute("INSERT INTO character_preferences (character_key, enabled, affection_tier, updated_at) "
        "VALUES ('aegis.fanmade/rapi', 1, 'romantic', 0)");
    raw.execute('PRAGMA user_version = 2');
    final migrated = AppDatabase(DatabaseConnection(NativeDatabase.opened(raw)));
    addTearDown(migrated.close);
    expect((await migrated.select(migrated.accounts).getSingle()).openingBalanceMinor, 5000);
    expect(await migrated.select(migrated.characterPreferences).get(), hasLength(1));
    expect(await migrated.select(migrated.goals).get(), isEmpty);
    expect(await migrated.select(migrated.xpEntries).get(), isEmpty);
    final v = await migrated.customSelect('PRAGMA user_version').getSingle();
    expect(v.data.values.first, migrated.schemaVersion);
  });

  test('migration v3 → v4 adds performance indexes and keeps M3 data', () async {
    final raw = sqlite3.openInMemory();
    raw.execute(File('test/fixtures/schema_v3.sql').readAsStringSync());
    raw.execute("INSERT INTO xp_entries (id, source_key, rule_id, rule_version, xp_delta, reason, created_at) "
        "VALUES ('x1', 'day:2026-11-30', 'daily_checkin', 1, 10, 'Check-in', 0)");
    raw.execute('PRAGMA user_version = 3');
    final migrated = AppDatabase(DatabaseConnection(NativeDatabase.opened(raw)));
    addTearDown(migrated.close);
    expect((await migrated.select(migrated.xpEntries).getSingle()).xpDelta, 10);
    final idx = await migrated.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get();
    expect(idx.map((r) => r.read<String>('name')), containsAll(['idx_xp_rule', 'idx_contrib_source']));
    final plan = await migrated.customSelect(
        "EXPLAIN QUERY PLAN SELECT COUNT(*) FROM xp_entries WHERE rule_id = 'x' AND created_at >= 0").get();
    expect(plan.map((r) => r.read<String>('detail')).join(), contains('idx_xp_rule'));
  });

  test('backup round-trip includes goals, budgets and progress', () async {
    await w.budgets.create(categoryId: 'sys.exp.food', periodKind: BudgetPeriodKind.month, limitMinor: 1000);
    final g = await w.goals.create(name: 'Laptop', targetMinor: 1000000);
    await w.goals.contribute(g.id, 250000);
    await w.expense(wallet, 900);
    final xp = await w.xp();

    const fast = KdfParams(memoryKib: 1024, iterations: 1, parallelism: 1);
    final bytes = await BackupService(db, kdf: fast).createBackup('passphrase-123');
    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    await BackupService(target).applyRestore(await BackupService.prepareRestore(bytes, 'passphrase-123'));

    expect(await target.select(target.budgets).get(), hasLength(1));
    expect(await target.select(target.budgetAlerts).get(), hasLength(2)); // 80% and 90%
    expect((await target.select(target.goalContributions).getSingle()).amountMinor, 250000);
    final restoredXp = await target.customSelect('SELECT SUM(xp_delta) AS s FROM xp_entries').getSingle();
    expect(restoredXp.read<int>('s'), xp);
    expect(await target.select(target.userAchievements).get(), isNotEmpty);
  });
}
