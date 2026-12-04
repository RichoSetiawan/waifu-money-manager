import 'package:drift/drift.dart';

import '../../features/accounts/domain/account.dart';
import '../../features/categories/domain/category.dart';
import '../../features/ledger/domain/ledger_transaction.dart';

// Schema v1 — Milestone 1 tables (TDD §5.2). Timestamps are stored as
// integer milliseconds since epoch (UTC) to keep SQL aggregates simple and
// preserve millisecond precision.

@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get valueJson => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {key};
}

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get type => textEnum<AccountType>()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  IntColumn get openingBalanceMinor => integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get parentId => text().nullable().references(Categories, #id)();
  TextColumn get kind => textEnum<CategoryKind>()();
  TextColumn get iconKey => text()();
  TextColumn get colorKey => text()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TransactionRow')
@TableIndex(name: 'idx_tx_status_time', columns: {#status, #occurredAtUtc})
@TableIndex(name: 'idx_tx_account_time', columns: {#accountId, #occurredAtUtc})
@TableIndex(name: 'idx_tx_counter_time', columns: {#counterAccountId, #occurredAtUtc})
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get type => textEnum<TransactionType>()();
  TextColumn get status => textEnum<TransactionStatus>()();
  IntColumn get amountMinor => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get counterAccountId => text().nullable().references(Accounts, #id)();
  IntColumn get occurredAtUtc => integer()();
  TextColumn get timezoneId => text()();
  TextColumn get merchant => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get voidedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  // Database-level guard rails mirroring TransactionValidator (defence in
  // depth: a bug in application code must not corrupt balances).
  @override
  List<String> get customConstraints => [
        'CHECK (amount_minor > 0)',
        "CHECK ((type = 'transfer' AND counter_account_id IS NOT NULL "
            'AND counter_account_id <> account_id) '
            "OR (type <> 'transfer' AND counter_account_id IS NULL))",
      ];
}

@DataClassName('TransactionSplitRow')
@TableIndex(name: 'idx_split_category_tx', columns: {#categoryId, #transactionId})
@TableIndex(name: 'idx_split_tx', columns: {#transactionId})
class TransactionSplits extends Table {
  TextColumn get id => text()();
  TextColumn get transactionId => text().references(Transactions, #id, onDelete: KeyAction.cascade)();
  TextColumn get categoryId => text().references(Categories, #id)();
  IntColumn get amountMinor => integer()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (amount_minor > 0)'];
}

@DataClassName('TransactionTagRow')
@TableIndex(name: 'idx_tag_tag', columns: {#tag})
class TransactionTags extends Table {
  TextColumn get transactionId => text().references(Transactions, #id, onDelete: KeyAction.cascade)();
  TextColumn get tag => text().withLength(min: 1, max: 32)();

  @override
  Set<Column> get primaryKey => {transactionId, tag};
}

/// Transactional outbox (TDD §6.3).
@DataClassName('DomainEventRow')
@TableIndex(name: 'idx_events_pending', columns: {#processedAt, #createdAt})
class DomainEvents extends Table {
  TextColumn get id => text()();
  TextColumn get eventType => text()();
  TextColumn get payloadJson => text()();
  IntColumn get createdAt => integer()();
  IntColumn get processedAt => integer().nullable()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ------------------------------------------------------------ schema v2
// Character content (Milestone 4). Pack files live on disk; the database
// only stores install metadata, user preferences and reaction history.

@DataClassName('InstalledPackRow')
class InstalledPacks extends Table {
  TextColumn get packId => text()();
  IntColumn get version => integer()();
  TextColumn get displayName => text()();
  TextColumn get manifestSha256 => text()();
  TextColumn get licenseJson => text()();
  /// `bundled` (shipped in the app) or `imported` (user zip).
  TextColumn get source => text()();
  IntColumn get installedAt => integer()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {packId};
}

@DataClassName('CharacterPreferenceRow')
class CharacterPreferences extends Table {
  /// `<pack_id>/<character_id>`.
  TextColumn get characterKey => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  TextColumn get affectionTier => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {characterKey};
}

/// One row per consumed event — the primary key makes the character
/// consumer idempotent (TDD §6.3). `character_key` is null when the event
/// produced no visible reaction (muted, cooldown, frequency roll...).
@DataClassName('CharacterReactionRow')
@TableIndex(name: 'idx_reactions_created', columns: {#createdAt})
class CharacterReactions extends Table {
  TextColumn get eventId => text()();
  TextColumn get characterKey => text().nullable()();
  TextColumn get dialogueId => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {eventId};
}

// ------------------------------------------------------------ schema v3
// Goals, budgets and gamification (Milestone 3, TDD §11). None of these
// tables affect balances: goals are virtual allocations and XP is not
// financial data.

@DataClassName('BudgetRow')
class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text().references(Categories, #id)();

  /// `week` | `month` — recurring; usage is computed per period.
  TextColumn get periodKind => text()();
  IntColumn get limitMinor => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();

  /// JSON list of percentages, e.g. `[80,90,100]`.
  TextColumn get thresholdsJson => text()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'CHECK (limit_minor > 0)',
        "CHECK (period_kind IN ('week', 'month'))",
      ];
}

/// One row per (budget, period, threshold) already announced, so a warning
/// fires when a threshold is crossed — not on every later expense.
@DataClassName('BudgetAlertRow')
class BudgetAlerts extends Table {
  TextColumn get budgetId => text().references(Budgets, #id, onDelete: KeyAction.cascade)();
  IntColumn get periodStartMs => integer()();
  IntColumn get threshold => integer()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {budgetId, periodStartMs, threshold};
}

@DataClassName('GoalRow')
class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  IntColumn get targetMinor => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  IntColumn get targetDateMs => integer().nullable()();

  /// `active` | `archived`. Completion is [completedAt] (set once).
  TextColumn get status => text()();
  TextColumn get iconKey => text().withDefault(const Constant('savings'))();
  IntColumn get priority => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get completedAt => integer().nullable()();

  // Transparent auto-allocation rule (TDD §11.1): a percentage of each
  // income, optionally only from one account, capped per income.
  IntColumn get autoPercent => integer().nullable()();
  TextColumn get autoAccountId => text().nullable().references(Accounts, #id)();
  IntColumn get autoCapMinor => integer().nullable()();

  /// true = allocations are proposed and wait for confirmation.
  BoolColumn get autoConfirm => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'CHECK (target_minor > 0)',
        "CHECK (status IN ('active', 'archived'))",
        'CHECK (auto_percent IS NULL OR (auto_percent BETWEEN 1 AND 100))',
        'CHECK (auto_cap_minor IS NULL OR auto_cap_minor > 0)',
      ];
}

/// Virtual allocations. Never moves money between wallets (TDD §11.1).
@DataClassName('GoalContributionRow')
@TableIndex(name: 'idx_contrib_goal', columns: {#goalId, #createdAt})
@TableIndex(name: 'idx_contrib_source', columns: {#sourceTransactionId}) // schema v4
class GoalContributions extends Table {
  TextColumn get id => text()();
  TextColumn get goalId => text().references(Goals, #id, onDelete: KeyAction.cascade)();

  /// Positive = allocate, negative = release.
  IntColumn get amountMinor => integer()();
  TextColumn get sourceTransactionId => text().nullable().references(Transactions, #id)();

  /// `confirmed` | `pending` (auto proposal) | `dismissed` | `reversed`
  /// (source income was voided). Only `confirmed` counts.
  TextColumn get status => text()();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {goalId, sourceTransactionId},
      ];

  @override
  List<String> get customConstraints => [
        'CHECK (amount_minor <> 0)',
        "CHECK (status IN ('confirmed', 'pending', 'dismissed', 'reversed'))",
      ];
}

/// Append-only XP ledger (TDD §11.3). `(source_key, rule_id)` is unique:
/// the same event can never be rewarded twice.
@DataClassName('XpEntryRow')
@TableIndex(name: 'idx_xp_created', columns: {#createdAt})
@TableIndex(name: 'idx_xp_rule', columns: {#ruleId, #createdAt}) // schema v4
class XpEntries extends Table {
  TextColumn get id => text()();

  /// Event id or a deterministic key such as `day:2026-11-30`.
  TextColumn get sourceKey => text()();
  TextColumn get ruleId => text()();
  IntColumn get ruleVersion => integer()();
  IntColumn get xpDelta => integer()();
  TextColumn get reason => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {sourceKey, ruleId},
      ];
}

/// Days (in the user's zone) on which the user kept the ledger.
@DataClassName('DailyCheckinRow')
class DailyCheckins extends Table {
  /// `YYYY-MM-DD` in the reporting time zone.
  TextColumn get localDate => text()();

  /// `logged` (recorded a transaction) | `no_spend` (confirmed a day
  /// without transactions).
  TextColumn get kind => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {localDate};
}

@DataClassName('UserAchievementRow')
class UserAchievements extends Table {
  TextColumn get code => text()();
  IntColumn get ruleVersion => integer()();
  IntColumn get unlockedAt => integer()();

  @override
  Set<Column> get primaryKey => {code};
}
