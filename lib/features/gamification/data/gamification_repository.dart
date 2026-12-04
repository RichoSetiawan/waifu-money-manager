import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/ids.dart';
import '../domain/gamification_rules.dart';

class XpEntry {
  const XpEntry({required this.ruleId, required this.xpDelta, required this.reason, required this.createdAtUtc});
  final String ruleId;
  final int xpDelta;
  final String reason;
  final DateTime createdAtUtc;
}

class Checkin {
  const Checkin(this.day, this.kind);
  final int day;
  final String kind;
}

/// Persistence for XP, check-ins and achievements. XP is append-only.
class GamificationRepository {
  GamificationRepository(this._db, {IdGenerator? ids}) : _ids = ids ?? uuidV4;
  final AppDatabase _db;
  final IdGenerator _ids;

  static const keyEnabled = 'gamification.enabled';
  static const keyMaxLevel = 'gamification.max_level_announced';

  // ---------------------------------------------------------------- settings

  Stream<bool> watchEnabled() => (_db.select(_db.appSettings)..where((s) => s.key.equals(keyEnabled)))
      .watchSingleOrNull()
      .map((r) => r == null ? true : jsonDecode(r.valueJson) == true);

  Future<bool> enabled() async {
    final r = await (_db.select(_db.appSettings)..where((s) => s.key.equals(keyEnabled))).getSingleOrNull();
    return r == null ? true : jsonDecode(r.valueJson) == true;
  }

  Future<void> setEnabled(bool v) => _put(keyEnabled, v);

  Future<int> maxLevelAnnounced() async {
    final r = await (_db.select(_db.appSettings)..where((s) => s.key.equals(keyMaxLevel))).getSingleOrNull();
    return r == null ? 1 : (jsonDecode(r.valueJson) as num).toInt();
  }

  Future<void> setMaxLevelAnnounced(int level) => _put(keyMaxLevel, level);

  Future<void> _put(String key, Object value) => _db.into(_db.appSettings).insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          key: key,
          valueJson: jsonEncode(value),
          updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
        ),
      );

  // ---------------------------------------------------------------------- XP

  /// Returns true if the entry was new (unique `(source_key, rule_id)`).
  Future<bool> award(String sourceKey, XpRule rule, DateTime atUtc, {int? xp, String? reason}) async {
    final row = await _db.into(_db.xpEntries).insertReturningOrNull(
          XpEntriesCompanion.insert(
            id: _ids(),
            sourceKey: sourceKey,
            ruleId: rule.id,
            ruleVersion: rule.version,
            xpDelta: xp ?? rule.xp,
            reason: reason ?? rule.label,
            createdAt: atUtc.millisecondsSinceEpoch,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return row != null;
  }

  Future<bool> hasEntry(String sourceKey, String ruleId) async =>
      await (_db.select(_db.xpEntries)..where((x) => x.sourceKey.equals(sourceKey) & x.ruleId.equals(ruleId)))
          .getSingleOrNull() !=
      null;

  Future<int> countRuleBetween(String ruleId, int startMs, int endMs) async {
    final r = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM xp_entries WHERE rule_id = ?1 AND created_at >= ?2 AND created_at < ?3',
      variables: [Variable.withString(ruleId), Variable.withInt(startMs), Variable.withInt(endMs)],
      readsFrom: {_db.xpEntries},
    ).getSingle();
    return r.read<int>('n');
  }

  Future<int> countRule(String ruleId) async {
    final r = await _db.customSelect('SELECT COUNT(*) AS n FROM xp_entries WHERE rule_id = ?1',
        variables: [Variable.withString(ruleId)], readsFrom: {_db.xpEntries}).getSingle();
    return r.read<int>('n');
  }

  Future<List<String>> sourceKeys(String ruleId) async {
    final rows = await (_db.select(_db.xpEntries)..where((x) => x.ruleId.equals(ruleId))).get();
    return [for (final r in rows) r.sourceKey];
  }

  static const _totalSql = 'SELECT COALESCE(SUM(xp_delta), 0) AS total FROM xp_entries';

  Future<int> totalXp() async =>
      (await _db.customSelect(_totalSql, readsFrom: {_db.xpEntries}).getSingle()).read<int>('total');

  Stream<int> watchTotalXp() =>
      _db.customSelect(_totalSql, readsFrom: {_db.xpEntries}).watchSingle().map((r) => r.read<int>('total'));

  Stream<List<XpEntry>> watchHistory({int limit = 100}) => (_db.select(_db.xpEntries)
        ..orderBy([(x) => OrderingTerm.desc(x.createdAt)])
        ..limit(limit))
      .watch()
      .map((rows) => [
            for (final r in rows)
              XpEntry(
                ruleId: r.ruleId,
                xpDelta: r.xpDelta,
                reason: r.reason,
                createdAtUtc: DateTime.fromMillisecondsSinceEpoch(r.createdAt, isUtc: true),
              ),
          ]);

  // ---------------------------------------------------------------- checkins

  Future<bool> checkIn(String dayKey, String kind, DateTime atUtc) async {
    final row = await _db.into(_db.dailyCheckins).insertReturningOrNull(
          DailyCheckinsCompanion.insert(localDate: dayKey, kind: kind, createdAt: atUtc.millisecondsSinceEpoch),
          mode: InsertMode.insertOrIgnore,
        );
    return row != null;
  }

  Future<Set<int>> activeDays() async =>
      {for (final r in await _db.select(_db.dailyCheckins).get()) StreakPolicy.parseDayKey(r.localDate)};

  Stream<Set<int>> watchActiveDays() => _db
      .select(_db.dailyCheckins)
      .watch()
      .map((rows) => {for (final r in rows) StreakPolicy.parseDayKey(r.localDate)});

  // ------------------------------------------------------------ achievements

  Future<bool> unlock(AchievementDef a, DateTime atUtc) async {
    final row = await _db.into(_db.userAchievements).insertReturningOrNull(
          UserAchievementsCompanion.insert(
              code: a.code, ruleVersion: a.version, unlockedAt: atUtc.millisecondsSinceEpoch),
          mode: InsertMode.insertOrIgnore,
        );
    return row != null;
  }

  Future<Set<String>> unlockedCodes() async =>
      {for (final r in await _db.select(_db.userAchievements).get()) r.code};

  Stream<Map<String, DateTime>> watchUnlocked() => _db.select(_db.userAchievements).watch().map((rows) => {
        for (final r in rows) r.code: DateTime.fromMillisecondsSinceEpoch(r.unlockedAt, isUtc: true),
      });

  // ------------------------------------------------------------------- stats

  Future<GamificationStats> stats() async {
    Future<int> count(String sql) async =>
        (await _db.customSelect(sql).getSingle()).data.values.first as int;
    final days = await activeDays();
    final today = days.isEmpty ? 0 : days.reduce((a, b) => a > b ? a : b);
    final monthKeys = await sourceKeys(XpRules.monthSaved.id);
    return GamificationStats(
      entries: await count("SELECT COUNT(*) FROM transactions WHERE status = 'posted'"),
      taggedEntries: await count("SELECT COUNT(DISTINCT t.id) FROM transactions t "
          "JOIN transaction_tags g ON g.transaction_id = t.id WHERE t.status = 'posted'"),
      bestStreak: StreakPolicy.compute(days, today).best,
      budgets: await count('SELECT COUNT(*) FROM budgets'),
      budgetsKept: await countRule(XpRules.budgetKept.id),
      goals: await count('SELECT COUNT(*) FROM goals'),
      goalsCompleted: await count('SELECT COUNT(*) FROM goals WHERE completed_at IS NOT NULL'),
      monthsSaved: monthKeys.length,
      bestSavingsRun: StreakPolicy.bestConsecutive(monthKeys.map(monthIndexOfKey).whereType<int>()),
      backups: await countRule(XpRules.backup.id),
    );
  }

  /// `month:2026-10` → 2026*12 + 10.
  static int? monthIndexOfKey(String key) {
    final m = RegExp(r'^month:(\d{4})-(\d{2})$').firstMatch(key);
    if (m == null) return null;
    return int.parse(m.group(1)!) * 12 + int.parse(m.group(2)!);
  }

  /// Wipes XP, check-ins and achievements. Ledger, goals and budgets stay.
  Future<void> reset() => _db.transaction(() async {
        await _db.delete(_db.xpEntries).go();
        await _db.delete(_db.dailyCheckins).go();
        await _db.delete(_db.userAchievements).go();
        await (_db.delete(_db.appSettings)..where((s) => s.key.equals(keyMaxLevel))).go();
      });
}
