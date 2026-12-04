import 'package:drift/drift.dart' show Variable;

import '../../../core/database/app_database.dart';
import '../../../core/database/outbox_writer.dart';
import '../../../core/errors/failures.dart';
import '../../../core/events/domain_event.dart';
import '../../../core/events/outbox_dispatcher.dart';
import '../../../core/ids.dart';
import '../../../core/time/report_period.dart';
import '../../../core/time/time_zones.dart';
import '../../budgets/data/budget_repository.dart';
import '../../budgets/domain/budget.dart';
import '../data/gamification_repository.dart';
import '../domain/gamification_rules.dart';

/// Gamification engine (TDD §11.3). Runs as an outbox consumer, i.e.
/// strictly *after* financial commits: it can never block or alter ledger
/// data, and every reward is idempotent through `(source_key, rule_id)`.
class GamificationService implements EventConsumer {
  GamificationService(
    this._db, {
    required Future<String> Function() timezone,
    IdGenerator? ids,
    Clock? clock,
    void Function()? onCommitted,
  })  : _repo = GamificationRepository(_db, ids: ids),
        _budgets = BudgetRepository(_db),
        _timezone = timezone,
        _ids = ids ?? uuidV4,
        _clock = clock ?? utcNow,
        _onCommitted = onCommitted;

  final AppDatabase _db;
  final GamificationRepository _repo;
  final BudgetRepository _budgets;
  final Future<String> Function() _timezone;
  final IdGenerator _ids;
  final Clock _clock;
  final void Function()? _onCommitted;

  GamificationRepository get repository => _repo;

  static const _accepted = {
    EventTypes.expensePosted,
    EventTypes.incomePosted,
    EventTypes.transferPosted,
    EventTypes.transactionVoided,
    EventTypes.dailyCheckIn,
    EventTypes.goalContributionAdded,
    EventTypes.goalCompleted,
    EventTypes.goalCreated,
    EventTypes.budgetCreated,
    EventTypes.backupCreated,
  };

  @override
  String get consumerId => 'gamification';

  @override
  bool accepts(String eventType) => _accepted.contains(eventType);

  @override
  Future<void> handle(DomainEvent event) async {
    if (!await _repo.enabled()) return;
    final tz = await _zoneFor(event);
    await _db.transaction(() async {
      final at = event.createdAtUtc;
      switch (event.type) {
        case EventTypes.expensePosted || EventTypes.incomePosted || EventTypes.transferPosted:
          await _onPosted(event, tz);
        case EventTypes.transactionVoided:
          final txId = event.payload['transactionId'] as String?;
          if (txId != null && await _repo.hasEntry('tx:$txId', XpRules.logEntry.id)) {
            await _repo.award('tx:$txId', XpRules.logEntryVoided, at);
          }
        case EventTypes.dailyCheckIn:
          final day = _dayOf(at, tz);
          // Only "today" can be confirmed: no back-filling streaks.
          if (event.payload['localDate'] == StreakPolicy.dayKey(day)) {
            await _checkIn(day, 'no_spend', at);
          }
        case EventTypes.goalContributionAdded:
          final id = event.payload['contributionId'] as String?;
          if (id != null && event.payload['positive'] == true) {
            final (start, end) = _dayRange(at, tz);
            if (await _repo.countRuleBetween(XpRules.goalContribution.id, start, end) <
                XpRules.goalContributionDailyCap) {
              await _repo.award('contrib:$id', XpRules.goalContribution, at);
            }
          }
        case EventTypes.goalCompleted:
          final id = event.payload['goalId'] as String?;
          if (id != null) await _repo.award('goal:$id', XpRules.goalCompleted, at);
        case EventTypes.backupCreated:
          await _repo.award('backup:${StreakPolicy.dayKey(_dayOf(at, tz))}', XpRules.backup, at);
      }
      await _closePeriods(_clock(), tz);
      await _evaluate(_clock());
    });
  }

  // ---------------------------------------------------------------- commands

  /// "No transactions today" — keeps the streak on frugal days.
  Future<void> checkInNoSpend() async {
    final tz = await _timezone();
    final now = _clock();
    await _db.appendEvent(DomainEvent(
      id: _ids(),
      type: EventTypes.dailyCheckIn,
      payload: {'localDate': StreakPolicy.dayKey(_dayOf(now, tz)), 'timezoneId': tz},
      createdAtUtc: now,
    ));
    _notify();
  }

  Future<void> recordBackup() async {
    await _db.appendEvent(
        DomainEvent(id: _ids(), type: EventTypes.backupCreated, payload: const {}, createdAtUtc: _clock()));
    _notify();
  }

  /// Evaluates closed periods and achievements (startup, re-enable).
  Future<void> tick() async {
    if (!await _repo.enabled()) return;
    final tz = await _timezone();
    await _db.transaction(() async {
      await _closePeriods(_clock(), tz);
      await _evaluate(_clock());
    });
    _notify();
  }

  Future<void> setEnabled(bool enabled) async {
    await _repo.setEnabled(enabled);
    if (enabled) await tick();
  }

  /// Clears XP, streak days and achievements; ledger, goals and budgets
  /// are untouched (TDD §11.3).
  Future<void> reset() async {
    try {
      await _repo.reset();
    } catch (_) {
      throw const ConflictFailure('Progres gagal direset. Tidak ada data yang berubah.');
    }
  }

  // ----------------------------------------------------------------- rules

  Future<void> _onPosted(DomainEvent event, String tz) async {
    final at = event.createdAtUtc;
    final txId = event.payload['transactionId'] as String?;
    if (txId == null) return;
    final (start, end) = _dayRange(at, tz);
    if (await _repo.countRuleBetween(XpRules.logEntry.id, start, end) < XpRules.logEntryDailyCap) {
      await _repo.award('tx:$txId', XpRules.logEntry, at);
    }
    // Streak days follow when the user *recorded*, in their zone.
    await _checkIn(_dayOf(at, tz), 'logged', at);
  }

  Future<void> _checkIn(int day, String kind, DateTime at) async {
    final key = StreakPolicy.dayKey(day);
    if (!await _repo.checkIn(key, kind, at)) return;
    await _repo.award('day:$key', XpRules.dailyCheckIn, at);

    final status = StreakPolicy.compute(await _repo.activeDays(), day);
    final bonus = XpRules.streakMilestones[status.current];
    if (bonus == null || status.runStartDay == null) return;
    final awarded = await _repo.award(
      'streak:${status.runStartDay}:${status.current}',
      XpRules.streakMilestone,
      at,
      xp: bonus,
      reason: 'Streak ${status.current} hari',
    );
    if (awarded) {
      await _db.appendEvent(DomainEvent(
        id: _ids(),
        type: EventTypes.dailyLedgerStreakReached,
        payload: {'days': status.current},
        createdAtUtc: at,
      ));
    }
  }

  /// Rewards for periods that have *closed*: budgets kept and surplus
  /// months. Bounded to the last few periods.
  Future<void> _closePeriods(DateTime now, String tz) async {
    for (final b in await _budgets.active()) {
      final periods = <ReportPeriod>[];
      var p = b.periodKind.periodOf(now, tz);
      for (var k = 0; k < XpRules.closedPeriodsLookback; k++) {
        p = p.previous();
        // Only full periods after the budget existed count.
        if (p.startUtc.isBefore(b.createdAtUtc)) break;
        periods.add(p);
      }
      for (final period in periods.reversed) {
        final key = 'budget:${b.id}:${period.startMs}';
        if (await _repo.hasEntry(key, XpRules.budgetKept.id)) continue;
        // Anti-farming: at most a few budget rewards per period.
        if (await _countKeptForPeriod(period.startMs) >= _maxBudgetRewardsPerPeriod) continue;
        if (await _budgets.spentIn(b, period) <= b.limitMinor) {
          await _repo.award(key, XpRules.budgetKept, now);
        }
      }
    }

    final firstTx = (await _db
            .customSelect("SELECT MIN(occurred_at_utc) AS t FROM transactions WHERE status = 'posted'")
            .getSingle())
        .readNullable<int>('t');
    if (firstTx == null) return;
    final months = <ReportPeriod>[];
    var m = ReportPeriod.monthOf(now, tz);
    for (var k = 0; k < XpRules.closedPeriodsLookback; k++) {
      m = m.previous();
      if (firstTx >= m.endMs) break;
      months.add(m);
    }
    for (final month in months.reversed) {
      final wall = TimeZones.toWallClock(month.startUtc, tz);
      final key = 'month:${wall.year}-${wall.month.toString().padLeft(2, '0')}';
      if (await _repo.hasEntry(key, XpRules.monthSaved.id)) continue;
      final r = await _db.customSelect('''
SELECT COALESCE(SUM(CASE WHEN type = 'income' THEN amount_minor END), 0) AS income,
       COALESCE(SUM(CASE WHEN type = 'expense' THEN amount_minor END), 0) AS expense
FROM transactions WHERE status = 'posted' AND currency_code = 'IDR'
  AND occurred_at_utc >= ?1 AND occurred_at_utc < ?2''',
          variables: [Variable.withInt(month.startMs), Variable.withInt(month.endMs)]).getSingle();
      final income = r.read<int>('income');
      if (income <= 0 || income <= r.read<int>('expense')) continue;
      if (!await _repo.award(key, XpRules.monthSaved, now, reason: 'Bulan surplus (${key.substring(6)})')) continue;
      final run = _runEndingAt(
        {for (final k in await _repo.sourceKeys(XpRules.monthSaved.id)) ?GamificationRepository.monthIndexOfKey(k)},
        wall.year * 12 + wall.month,
      );
      if (run >= 2) {
        await _db.appendEvent(DomainEvent(
            id: _ids(), type: EventTypes.savingsStreakReached, payload: {'months': run}, createdAtUtc: now));
      }
    }
  }

  static const _maxBudgetRewardsPerPeriod = 5;

  Future<int> _countKeptForPeriod(int periodStartMs) async {
    final keys = await _repo.sourceKeys(XpRules.budgetKept.id);
    return keys.where((k) => k.endsWith(':$periodStartMs')).length;
  }

  static int _runEndingAt(Set<int> months, int month) {
    var run = 0;
    while (months.contains(month - run)) {
      run++;
    }
    return run;
  }

  Future<void> _evaluate(DateTime now) async {
    final stats = await _repo.stats();
    final unlocked = await _repo.unlockedCodes();
    for (final a in Achievements.all) {
      if (unlocked.contains(a.code) || !a.unlockedBy(stats)) continue;
      if (!await _repo.unlock(a, now)) continue;
      await _repo.award('ach:${a.code}', XpRules.achievement, now, xp: a.xp, reason: 'Achievement: ${a.title}');
      await _db.appendEvent(DomainEvent(
          id: _ids(), type: EventTypes.achievementUnlocked, payload: {'code': a.code}, createdAtUtc: now));
    }
    final level = LevelPolicy.of(await _repo.totalXp()).level;
    if (level > await _repo.maxLevelAnnounced()) {
      await _repo.setMaxLevelAnnounced(level);
      await _db.appendEvent(
          DomainEvent(id: _ids(), type: EventTypes.levelUp, payload: {'level': level}, createdAtUtc: now));
    }
  }

  // ----------------------------------------------------------------- helpers

  Future<String> _zoneFor(DomainEvent e) async {
    final z = e.payload['timezoneId'];
    if (z is String && TimeZones.isSupported(z)) return z;
    return _timezone();
  }

  static int _dayOf(DateTime instant, String tz) => StreakPolicy.dayNumber(TimeZones.toWallClock(instant, tz));

  static (int, int) _dayRange(DateTime instant, String tz) {
    final p = ReportPeriod.day(instant, tz);
    return (p.startMs, p.endMs);
  }

  void _notify() {
    try {
      _onCommitted?.call();
    } catch (_) {}
  }
}
