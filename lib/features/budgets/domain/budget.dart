import '../../../core/time/report_period.dart';

/// Recurring spending limit for a category (and its subcategories when the
/// category is a parent). TDD §11.2.
enum BudgetPeriodKind { week, month }

extension BudgetPeriodKindX on BudgetPeriodKind {
  String get label => switch (this) {
        BudgetPeriodKind.week => 'Mingguan',
        BudgetPeriodKind.month => 'Bulanan',
      };

  ReportPeriod periodOf(DateTime instantUtc, String zoneId) => switch (this) {
        BudgetPeriodKind.week => ReportPeriod.week(instantUtc, zoneId),
        BudgetPeriodKind.month => ReportPeriod.monthOf(instantUtc, zoneId),
      };
}

class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.periodKind,
    required this.limitMinor,
    required this.currencyCode,
    required this.thresholds,
    required this.isArchived,
    required this.createdAtUtc,
  });

  final String id;
  final String categoryId;
  final BudgetPeriodKind periodKind;
  final int limitMinor;
  final String currencyCode;

  /// Ascending percentages, e.g. `[80, 90, 100]`.
  final List<int> thresholds;
  final bool isArchived;
  final DateTime createdAtUtc;
}

/// Pure threshold rules.
abstract final class BudgetPolicy {
  static const defaultThresholds = [80, 90, 100];

  /// Validates and normalises user thresholds: 1..200 %, unique, sorted.
  static List<int>? normalizeThresholds(Iterable<int> raw) {
    final set = <int>{};
    for (final t in raw) {
      if (t < 1 || t > 200) return null;
      set.add(t);
    }
    if (set.isEmpty || set.length > 5) return null;
    return set.toList()..sort();
  }

  /// Percentage of the limit used, rounded down (integer math only).
  static int percentUsed(int spentMinor, int limitMinor) =>
      limitMinor <= 0 ? 0 : (spentMinor * 100) ~/ limitMinor;

  /// Thresholds reached by [spentMinor].
  static List<int> reached(int spentMinor, int limitMinor, List<int> thresholds) {
    final pct = percentUsed(spentMinor, limitMinor);
    return [for (final t in thresholds) if (pct >= t) t];
  }

  /// Thresholds that are reached now but were not announced before. Only
  /// the highest one deserves a notification; all of them get recorded.
  static List<int> newlyCrossed(int spentMinor, int limitMinor, List<int> thresholds, Set<int> alreadyAlerted) =>
      [for (final t in reached(spentMinor, limitMinor, thresholds)) if (!alreadyAlerted.contains(t)) t];
}

class BudgetUsage {
  const BudgetUsage({required this.budget, required this.period, required this.spentMinor});
  final Budget budget;
  final ReportPeriod period;
  final int spentMinor;

  int get remainingMinor => budget.limitMinor - spentMinor;
  int get percent => BudgetPolicy.percentUsed(spentMinor, budget.limitMinor);
  double get ratio => budget.limitMinor == 0 ? 0 : spentMinor / budget.limitMinor;
}
