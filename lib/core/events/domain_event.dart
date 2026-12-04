/// Event contracts for the transactional outbox (TDD §6.3, ADR-005).
///
/// Payloads are deliberately minimal: consumers (gamification, character)
/// get IDs, types, timestamps and tags — not amounts, account numbers or
/// merchant names (TDD §7.1).
abstract final class EventTypes {
  static const expensePosted = 'ExpensePosted';
  static const incomePosted = 'IncomePosted';
  static const transferPosted = 'TransferPosted';
  static const transactionVoided = 'TransactionVoided';
  static const budgetThresholdCrossed = 'BudgetThresholdCrossed';
  static const goalContributionAdded = 'GoalContributionAdded';
  static const goalCompleted = 'GoalCompleted';
  static const savingsStreakReached = 'SavingsStreakReached';
  static const dailyLedgerStreakReached = 'DailyLedgerStreakReached';
  static const achievementUnlocked = 'AchievementUnlocked';
  static const levelUp = 'LevelUp';

  /// User confirmed a day without transactions (keeps the streak).
  static const dailyCheckIn = 'DailyCheckIn';
  static const backupCreated = 'BackupCreated';
  static const budgetCreated = 'BudgetCreated';
  static const goalCreated = 'GoalCreated';
}

class DomainEvent {
  const DomainEvent({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAtUtc,
    this.attempts = 0,
  });

  /// UUID; also the idempotency key for every consumer.
  final String id;
  final String type;
  final Map<String, Object?> payload;
  final DateTime createdAtUtc;
  final int attempts;

  @override
  String toString() => 'DomainEvent($type, $id)';
}
