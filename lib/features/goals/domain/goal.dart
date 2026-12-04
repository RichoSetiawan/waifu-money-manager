/// Savings goals with virtual allocation (TDD §11.1). Pure Dart.
library;

enum GoalStatus { active, archived }

enum ContributionStatus { confirmed, pending, dismissed, reversed }

class AutoAllocationRule {
  const AutoAllocationRule({required this.percent, this.accountId, this.capMinor, this.requireConfirmation = true});

  /// 1..100 % of each income.
  final int percent;

  /// Only incomes into this account; null = any account.
  final String? accountId;

  /// Maximum per income; null = no cap besides the remaining target.
  final int? capMinor;

  /// true = proposals wait for the user (preview/confirmation).
  final bool requireConfirmation;
}

class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.targetMinor,
    required this.currencyCode,
    required this.status,
    required this.iconKey,
    required this.priority,
    required this.createdAtUtc,
    this.targetDateUtc,
    this.completedAtUtc,
    this.autoRule,
  });

  final String id;
  final String name;
  final int targetMinor;
  final String currencyCode;
  final GoalStatus status;
  final String iconKey;

  /// Lower runs first for auto-allocation.
  final int priority;
  final DateTime createdAtUtc;
  final DateTime? targetDateUtc;

  /// Set the first time the goal reached its target; never cleared.
  final DateTime? completedAtUtc;
  final AutoAllocationRule? autoRule;

  bool get isActive => status == GoalStatus.active;
}

class GoalContribution {
  const GoalContribution({
    required this.id,
    required this.goalId,
    required this.amountMinor,
    required this.status,
    required this.createdAtUtc,
    this.sourceTransactionId,
    this.note,
  });

  final String id;
  final String goalId;
  final int amountMinor;
  final ContributionStatus status;
  final DateTime createdAtUtc;
  final String? sourceTransactionId;
  final String? note;
}

class GoalProgress {
  const GoalProgress({required this.goal, required this.allocatedMinor, required this.pendingMinor});
  final Goal goal;

  /// Sum of confirmed contributions (can't go below zero in practice).
  final int allocatedMinor;

  /// Sum of pending auto-allocation proposals.
  final int pendingMinor;

  int get remainingMinor => (goal.targetMinor - allocatedMinor).clamp(0, goal.targetMinor);
  bool get reached => allocatedMinor >= goal.targetMinor;
  double get ratio => (allocatedMinor / goal.targetMinor).clamp(0, 1).toDouble();

  /// Amount per remaining month needed to reach the target by its date,
  /// or null without a date / when already reached / when overdue.
  int? perMonthNeeded(DateTime nowUtc) {
    final due = goal.targetDateUtc;
    if (due == null || reached || !due.isAfter(nowUtc)) return null;
    final months = ((due.year - nowUtc.year) * 12 + due.month - nowUtc.month).clamp(1, 1200);
    return (remainingMinor + months - 1) ~/ months;
  }
}

class PlannedAllocation {
  const PlannedAllocation({required this.goalId, required this.amountMinor, required this.requireConfirmation});
  final String goalId;
  final int amountMinor;
  final bool requireConfirmation;
}

/// Transparent auto-allocation (TDD §11.1): percentage of an income,
/// account filter, per-income cap, never more than the remaining target,
/// and never more than the income itself across all goals. Integer math.
abstract final class AutoAllocationPolicy {
  static List<PlannedAllocation> plan({
    required int incomeMinor,
    required String incomeAccountId,
    required String currencyCode,
    required List<GoalProgress> goals,
  }) {
    final ordered = [
      for (final g in goals)
        if (g.goal.isActive && g.goal.autoRule != null && g.goal.currencyCode == currencyCode) g,
    ]..sort((a, b) {
        final p = a.goal.priority.compareTo(b.goal.priority);
        return p != 0 ? p : a.goal.createdAtUtc.compareTo(b.goal.createdAtUtc);
      });

    var budget = incomeMinor;
    final out = <PlannedAllocation>[];
    for (final g in ordered) {
      if (budget <= 0) break;
      final rule = g.goal.autoRule!;
      if (rule.accountId != null && rule.accountId != incomeAccountId) continue;
      // Pending proposals already "reserve" part of the remaining target.
      final remaining = g.remainingMinor - g.pendingMinor;
      if (remaining <= 0) continue;
      var amount = (incomeMinor * rule.percent) ~/ 100;
      if (rule.capMinor != null && amount > rule.capMinor!) amount = rule.capMinor!;
      if (amount > remaining) amount = remaining;
      if (amount > budget) amount = budget;
      if (amount <= 0) continue;
      budget -= amount;
      out.add(PlannedAllocation(goalId: g.goal.id, amountMinor: amount, requireConfirmation: rule.requireConfirmation));
    }
    return out;
  }
}
