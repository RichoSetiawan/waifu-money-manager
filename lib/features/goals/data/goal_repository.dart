import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/goal.dart';

class PendingProposal {
  const PendingProposal({required this.contribution, required this.goalName, required this.currencyCode});
  final GoalContribution contribution;
  final String goalName;
  final String currencyCode;
}

class GoalRepository {
  GoalRepository(this._db);
  final AppDatabase _db;

  static DateTime? _dt(int? ms) => ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

  static Goal fromRow(GoalRow r) => Goal(
        id: r.id,
        name: r.name,
        targetMinor: r.targetMinor,
        currencyCode: r.currencyCode,
        status: GoalStatus.values.byName(r.status),
        iconKey: r.iconKey,
        priority: r.priority,
        createdAtUtc: _dt(r.createdAt)!,
        targetDateUtc: _dt(r.targetDateMs),
        completedAtUtc: _dt(r.completedAt),
        autoRule: r.autoPercent == null
            ? null
            : AutoAllocationRule(
                percent: r.autoPercent!,
                accountId: r.autoAccountId,
                capMinor: r.autoCapMinor,
                requireConfirmation: r.autoConfirm,
              ),
      );

  static GoalContribution contributionFromRow(GoalContributionRow r) => GoalContribution(
        id: r.id,
        goalId: r.goalId,
        amountMinor: r.amountMinor,
        status: ContributionStatus.values.byName(r.status),
        createdAtUtc: _dt(r.createdAt)!,
        sourceTransactionId: r.sourceTransactionId,
        note: r.note,
      );

  GoalsCompanion _companion(Goal g) => GoalsCompanion.insert(
        id: g.id,
        name: g.name,
        targetMinor: g.targetMinor,
        currencyCode: g.currencyCode,
        targetDateMs: Value(g.targetDateUtc?.millisecondsSinceEpoch),
        status: g.status.name,
        iconKey: Value(g.iconKey),
        priority: Value(g.priority),
        createdAt: g.createdAtUtc.millisecondsSinceEpoch,
        completedAt: Value(g.completedAtUtc?.millisecondsSinceEpoch),
        autoPercent: Value(g.autoRule?.percent),
        autoAccountId: Value(g.autoRule?.accountId),
        autoCapMinor: Value(g.autoRule?.capMinor),
        autoConfirm: Value(g.autoRule?.requireConfirmation ?? true),
      );

  Future<void> insert(Goal g) => _db.into(_db.goals).insert(_companion(g));

  Future<void> replace(Goal g) => _db.update(_db.goals).replace(_companion(g));

  Future<void> delete(String id) async {
    await (_db.delete(_db.goals)..where((g) => g.id.equals(id))).go();
  }

  Future<Goal?> find(String id) async {
    final r = await (_db.select(_db.goals)..where((g) => g.id.equals(id))).getSingleOrNull();
    return r == null ? null : fromRow(r);
  }

  Future<void> markCompleted(String id, DateTime atUtc) async {
    await (_db.update(_db.goals)..where((g) => g.id.equals(id) & g.completedAt.isNull()))
        .write(GoalsCompanion(completedAt: Value(atUtc.millisecondsSinceEpoch)));
  }

  static const _progressSql = '''
SELECT g.*,
  COALESCE((SELECT SUM(c.amount_minor) FROM goal_contributions c WHERE c.goal_id = g.id AND c.status = 'confirmed'), 0) AS allocated,
  COALESCE((SELECT SUM(c.amount_minor) FROM goal_contributions c WHERE c.goal_id = g.id AND c.status = 'pending'), 0) AS pending
FROM goals g''';

  GoalProgress _progressFrom(QueryRow r) => GoalProgress(
        goal: fromRow(_db.goals.map(r.data)),
        allocatedMinor: r.read<int>('allocated'),
        pendingMinor: r.read<int>('pending'),
      );

  Stream<List<GoalProgress>> watchProgress() => _db
      .customSelect('$_progressSql ORDER BY g.status, g.completed_at IS NOT NULL, g.priority, g.created_at',
          readsFrom: {_db.goals, _db.goalContributions})
      .watch()
      .map((rows) => [for (final r in rows) _progressFrom(r)]);

  Future<GoalProgress?> progressOf(String goalId) async {
    final r = await _db.customSelect('$_progressSql WHERE g.id = ?1',
        variables: [Variable.withString(goalId)], readsFrom: {_db.goals, _db.goalContributions}).getSingleOrNull();
    return r == null ? null : _progressFrom(r);
  }

  Future<List<GoalProgress>> activeProgress() async {
    final rows = await _db.customSelect("$_progressSql WHERE g.status = 'active'",
        readsFrom: {_db.goals, _db.goalContributions}).get();
    return [for (final r in rows) _progressFrom(r)];
  }

  Future<bool> insertContribution(GoalContribution c) async {
    final row = await _db.into(_db.goalContributions).insertReturningOrNull(
          GoalContributionsCompanion.insert(
            id: c.id,
            goalId: c.goalId,
            amountMinor: c.amountMinor,
            sourceTransactionId: Value(c.sourceTransactionId),
            status: c.status.name,
            note: Value(c.note),
            createdAt: c.createdAtUtc.millisecondsSinceEpoch,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return row != null;
  }

  Future<GoalContribution?> findContribution(String id) async {
    final r = await (_db.select(_db.goalContributions)..where((c) => c.id.equals(id))).getSingleOrNull();
    return r == null ? null : contributionFromRow(r);
  }

  Future<void> setContributionStatus(String id, ContributionStatus status) async {
    await (_db.update(_db.goalContributions)..where((c) => c.id.equals(id)))
        .write(GoalContributionsCompanion(status: Value(status.name)));
  }

  /// Marks contributions created from [transactionId] as reversed.
  Future<int> reverseFromSource(String transactionId) => (_db.update(_db.goalContributions)
        ..where((c) =>
            c.sourceTransactionId.equals(transactionId) & c.status.isIn(const ['confirmed', 'pending'])))
      .write(const GoalContributionsCompanion(status: Value('reversed')));

  Stream<List<GoalContribution>> watchContributions(String goalId) => (_db.select(_db.goalContributions)
        ..where((c) => c.goalId.equals(goalId))
        ..orderBy([(c) => OrderingTerm.desc(c.createdAt)]))
      .watch()
      .map((rows) => [for (final r in rows) contributionFromRow(r)]);

  Stream<List<PendingProposal>> watchPending() {
    final q = _db.select(_db.goalContributions).join([
      innerJoin(_db.goals, _db.goals.id.equalsExp(_db.goalContributions.goalId)),
    ])
      ..where(_db.goalContributions.status.equals('pending'))
      ..orderBy([OrderingTerm.desc(_db.goalContributions.createdAt)]);
    return q.watch().map((rows) => [
          for (final r in rows)
            PendingProposal(
              contribution: contributionFromRow(r.readTable(_db.goalContributions)),
              goalName: r.readTable(_db.goals).name,
              currencyCode: r.readTable(_db.goals).currencyCode,
            ),
        ]);
  }

  /// Confirmed allocations of active goals per currency (for the
  /// "allocated more than you have" hint).
  Stream<Map<String, int>> watchAllocatedByCurrency() => _db
      .customSelect('''
SELECT g.currency_code AS cur, COALESCE(SUM(c.amount_minor), 0) AS total
FROM goals g JOIN goal_contributions c ON c.goal_id = g.id
WHERE g.status = 'active' AND c.status = 'confirmed'
GROUP BY g.currency_code''', readsFrom: {_db.goals, _db.goalContributions})
      .watch()
      .map((rows) => {for (final r in rows) r.read<String>('cur'): r.read<int>('total')});
}
