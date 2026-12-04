import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/report_period.dart';
import '../domain/budget.dart';

/// Drift access for budgets. Spending is always derived from posted
/// expense *splits* (never transfers), including subcategories.
class BudgetRepository {
  BudgetRepository(this._db);
  final AppDatabase _db;

  static Budget fromRow(BudgetRow r) => Budget(
        id: r.id,
        categoryId: r.categoryId,
        periodKind: BudgetPeriodKind.values.byName(r.periodKind),
        limitMinor: r.limitMinor,
        currencyCode: r.currencyCode,
        thresholds: [for (final t in jsonDecode(r.thresholdsJson) as List) (t as num).toInt()],
        isArchived: r.isArchived,
        createdAtUtc: DateTime.fromMillisecondsSinceEpoch(r.createdAt, isUtc: true),
      );

  Future<void> insert(Budget b) => _db.into(_db.budgets).insert(BudgetsCompanion.insert(
        id: b.id,
        categoryId: b.categoryId,
        periodKind: b.periodKind.name,
        limitMinor: b.limitMinor,
        currencyCode: b.currencyCode,
        thresholdsJson: jsonEncode(b.thresholds),
        isArchived: Value(b.isArchived),
        createdAt: b.createdAtUtc.millisecondsSinceEpoch,
      ));

  Future<void> update(String id, {int? limitMinor, List<int>? thresholds, bool? isArchived}) async {
    await (_db.update(_db.budgets)..where((b) => b.id.equals(id))).write(BudgetsCompanion(
      limitMinor: limitMinor == null ? const Value.absent() : Value(limitMinor),
      thresholdsJson: thresholds == null ? const Value.absent() : Value(jsonEncode(thresholds)),
      isArchived: isArchived == null ? const Value.absent() : Value(isArchived),
    ));
  }

  Future<void> delete(String id) async {
    await (_db.delete(_db.budgets)..where((b) => b.id.equals(id))).go();
  }

  Future<Budget?> find(String id) async {
    final r = await (_db.select(_db.budgets)..where((b) => b.id.equals(id))).getSingleOrNull();
    return r == null ? null : fromRow(r);
  }

  Future<List<Budget>> active() async =>
      [for (final r in await (_db.select(_db.budgets)..where((b) => b.isArchived.equals(false))).get()) fromRow(r)];

  Future<bool> existsFor(String categoryId, BudgetPeriodKind kind, String currency) async {
    final r = await (_db.select(_db.budgets)
          ..where((b) =>
              b.categoryId.equals(categoryId) &
              b.periodKind.equals(kind.name) &
              b.currencyCode.equals(currency) &
              b.isArchived.equals(false)))
        .get();
    return r.isNotEmpty;
  }

  static const _spentSql = '''
COALESCE((SELECT SUM(s.amount_minor) FROM transaction_splits s
  JOIN transactions t ON t.id = s.transaction_id
  JOIN categories c ON c.id = s.category_id
  WHERE t.status = 'posted' AND t.type = 'expense' AND t.currency_code = b.currency_code
    AND (s.category_id = b.category_id OR c.parent_id = b.category_id)
    AND t.occurred_at_utc >= %START% AND t.occurred_at_utc < %END%), 0)''';

  Future<int> spentIn(Budget budget, ReportPeriod period) async {
    final sql = 'SELECT ${_spentSql.replaceAll('%START%', '?2').replaceAll('%END%', '?3')} AS spent '
        'FROM budgets b WHERE b.id = ?1';
    final r = await _db.customSelect(sql, variables: [
      Variable.withString(budget.id),
      Variable.withInt(period.startMs),
      Variable.withInt(period.endMs),
    ], readsFrom: {
      _db.budgets,
      _db.transactions,
      _db.transactionSplits,
      _db.categories
    }).getSingle();
    return r.read<int>('spent');
  }

  /// Usage of every active budget in the period containing [nowUtc].
  Stream<List<BudgetUsage>> watchUsage(DateTime nowUtc, String zoneId) {
    final week = BudgetPeriodKind.week.periodOf(nowUtc, zoneId);
    final month = BudgetPeriodKind.month.periodOf(nowUtc, zoneId);
    final spent = _spentSql
        .replaceAll('%START%', "(CASE b.period_kind WHEN 'week' THEN ?1 ELSE ?3 END)")
        .replaceAll('%END%', "(CASE b.period_kind WHEN 'week' THEN ?2 ELSE ?4 END)");
    return _db.customSelect(
      'SELECT b.*, $spent AS spent FROM budgets b WHERE b.is_archived = 0 ORDER BY b.created_at',
      variables: [
        Variable.withInt(week.startMs),
        Variable.withInt(week.endMs),
        Variable.withInt(month.startMs),
        Variable.withInt(month.endMs),
      ],
      readsFrom: {_db.budgets, _db.transactions, _db.transactionSplits, _db.categories},
    ).watch().map((rows) => [
          for (final r in rows)
            () {
              final b = fromRow(_db.budgets.map(r.data));
              return BudgetUsage(
                budget: b,
                period: b.periodKind == BudgetPeriodKind.week ? week : month,
                spentMinor: r.read<int>('spent'),
              );
            }(),
        ]);
  }

  /// Active budgets that cover any of [categoryIds] directly or as parent.
  Future<List<Budget>> coveringCategories(Iterable<String> categoryIds) async {
    final ids = categoryIds.toSet();
    if (ids.isEmpty) return const [];
    final cats = await (_db.select(_db.categories)..where((c) => c.id.isIn(ids))).get();
    final keys = {...ids, for (final c in cats) if (c.parentId != null) c.parentId!};
    final rows =
        await (_db.select(_db.budgets)..where((b) => b.isArchived.equals(false) & b.categoryId.isIn(keys))).get();
    return [for (final r in rows) fromRow(r)];
  }

  Future<Set<int>> alerted(String budgetId, int periodStartMs) async {
    final rows = await (_db.select(_db.budgetAlerts)
          ..where((a) => a.budgetId.equals(budgetId) & a.periodStartMs.equals(periodStartMs)))
        .get();
    return {for (final r in rows) r.threshold};
  }

  Future<void> recordAlert(String budgetId, int periodStartMs, int threshold, DateTime atUtc) =>
      _db.into(_db.budgetAlerts).insert(
            BudgetAlertsCompanion.insert(
              budgetId: budgetId,
              periodStartMs: periodStartMs,
              threshold: threshold,
              createdAt: atUtc.millisecondsSinceEpoch,
            ),
            mode: InsertMode.insertOrIgnore,
          );
}
