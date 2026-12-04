import 'package:drift/drift.dart';

import '../../features/accounts/domain/account.dart';
import '../../features/categories/domain/category.dart';
import '../../features/ledger/domain/ledger_transaction.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  AppSettings,
  Accounts,
  Categories,
  Transactions,
  TransactionSplits,
  TransactionTags,
  DomainEvents,
  InstalledPacks,
  CharacterPreferences,
  CharacterReactions,
  Budgets,
  BudgetAlerts,
  Goals,
  GoalContributions,
  XpEntries,
  DailyCheckins,
  UserAchievements,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 4;

  /// Tables introduced after v1, with the schema version that added them.
  /// Used by migrations and by restore of older backups.
  static const tablesAddedIn = {
    'installed_packs': 2,
    'character_preferences': 2,
    'character_reactions': 2,
    'budgets': 3,
    'budget_alerts': 3,
    'goals': 3,
    'goal_contributions': 3,
    'xp_entries': 3,
    'daily_checkins': 3,
    'user_achievements': 3,
  };

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seedSystemCategories();
        },
        onUpgrade: (m, from, to) async {
          // Each released schema version gets an explicit, tested step here
          // (TDD §14.2). Never drop financial tables in a migration.
          if (from < 2) {
            await m.createTable(installedPacks);
            await m.createTable(characterPreferences);
            await m.createTable(characterReactions);
            await m.createIndex(idxReactionsCreated);
          }
          if (from < 3) {
            await m.createTable(budgets);
            await m.createTable(budgetAlerts);
            await m.createTable(goals);
            await m.createTable(goalContributions);
            await m.createIndex(idxContribGoal);
            await m.createTable(xpEntries);
            await m.createIndex(idxXpCreated);
            await m.createTable(dailyCheckins);
            await m.createTable(userAchievements);
          }
          if (from < 4) {
            // Performance: gamification queries by rule, void reversal by
            // source. (createTable above does not create indexes.)
            await m.createIndex(idxXpRule);
            await m.createIndex(idxContribSource);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _seedSystemCategories() async {
    await batch((b) {
      var order = 0;
      for (final s in DefaultCategories.all) {
        b.insert(
          categories,
          CategoriesCompanion.insert(
            id: s.id,
            name: s.name,
            parentId: Value(s.parentId),
            kind: s.kind,
            iconKey: s.iconKey,
            colorKey: s.colorKey,
            isSystem: const Value(true),
            sortOrder: Value(order++),
          ),
        );
      }
    });
  }
}
