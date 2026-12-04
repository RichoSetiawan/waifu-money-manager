/// Gamification rules (TDD §7.3, §11.3). Pure Dart, versioned.
///
/// Principles:
/// - XP rewards *behaviour* (keeping the ledger, reviewing budgets,
///   finishing goals) — never amounts spent or earned.
/// - Exceeding a budget is never rewarded and never punished.
/// - Every rule has a version so awarded XP stays auditable.
library;

class XpRule {
  const XpRule(this.id, this.version, this.xp, this.label);
  final String id;
  final int version;
  final int xp;
  final String label;
}

abstract final class XpRules {
  /// Per recorded transaction, max [logEntryDailyCap] per local day.
  static const logEntry = XpRule('log_entry', 1, 5, 'Mencatat transaksi');
  static const logEntryDailyCap = 10;

  /// Reverses [logEntry] when that transaction is voided (anti-farming).
  static const logEntryVoided = XpRule('log_entry_void', 1, -5, 'Transaksi dibatalkan');

  /// First check-in of a local day (a transaction or "no spending today").
  static const dailyCheckIn = XpRule('daily_checkin', 1, 10, 'Check-in harian');

  static const streakMilestone = XpRule('streak_milestone', 1, 0, 'Streak pencatatan');
  static const goalContribution = XpRule('goal_contribution', 1, 5, 'Menabung untuk target');
  static const goalContributionDailyCap = 3;
  static const goalCompleted = XpRule('goal_completed', 1, 100, 'Target tercapai');

  /// A closed budget period whose spending stayed within the limit.
  static const budgetKept = XpRule('budget_kept', 1, 30, 'Anggaran terjaga');

  /// A closed month with income > expense (saving behaviour, not amount).
  static const monthSaved = XpRule('month_saved', 1, 30, 'Bulan surplus');
  static const achievement = XpRule('achievement', 1, 0, 'Achievement');
  static const backup = XpRule('backup_created', 1, 15, 'Membuat backup');

  static const streakMilestones = {3: 15, 7: 30, 14: 50, 30: 100, 60: 150, 100: 250, 180: 300, 365: 500};

  /// Only the last few closed periods are evaluated (bounded work).
  static const closedPeriodsLookback = 3;
}

class LevelInfo {
  const LevelInfo({required this.level, required this.xpIntoLevel, required this.xpForNext, required this.totalXp});
  final int level;
  final int xpIntoLevel;
  final int xpForNext;
  final int totalXp;
  double get ratio => xpForNext == 0 ? 0 : xpIntoLevel / xpForNext;
}

abstract final class LevelPolicy {
  /// XP needed to go from [level] to level + 1: 100, 150, 200, ...
  static int xpToAdvance(int level) => 100 + (level - 1) * 50;

  static LevelInfo of(int totalXp) {
    var level = 1;
    var rest = totalXp < 0 ? 0 : totalXp;
    while (rest >= xpToAdvance(level)) {
      rest -= xpToAdvance(level);
      level++;
    }
    return LevelInfo(level: level, xpIntoLevel: rest, xpForNext: xpToAdvance(level), totalXp: totalXp);
  }

  static String title(int level) => switch (level) {
        < 3 => 'Pencatat Pemula',
        < 6 => 'Penjaga Dompet',
        < 10 => 'Ahli Anggaran',
        < 15 => 'Strategis Keuangan',
        < 25 => 'Bendahara Elit',
        _ => 'Legenda Aegis',
      };
}

class StreakStatus {
  const StreakStatus({
    required this.current,
    required this.best,
    required this.freezes,
    required this.activeToday,
    required this.runStartDay,
  });

  final int current;
  final int best;

  /// Freeze tokens available (cover a missed day, e.g. a holiday).
  final int freezes;
  final bool activeToday;

  /// Day number of the first day of the current run (null if none).
  final int? runStartDay;
}

/// Daily ledger streak (TDD §7.3: clear rules for time zone, days without
/// transactions and holidays):
/// - Days are calendar days in the reporting time zone.
/// - A day counts when the user recorded a transaction OR confirmed
///   "no transactions today" (so frugal days don't break the streak).
/// - Today not being logged yet never breaks the streak.
/// - Every 7 consecutive active days earn a freeze token (max 2). A missed
///   day consumes a token instead of breaking the streak; it does not add
///   to the count.
abstract final class StreakPolicy {
  static const version = 1;
  static const maxFreezes = 2;
  static const freezeEvery = 7;

  /// Calendar day number for an instant in a zone (days since 1970-01-01).
  static int dayNumber(DateTime wallClockDate) =>
      DateTime.utc(wallClockDate.year, wallClockDate.month, wallClockDate.day).millisecondsSinceEpoch ~/ 86400000;

  static int parseDayKey(String key) {
    final p = key.split('-');
    return dayNumber(DateTime.utc(int.parse(p[0]), int.parse(p[1]), int.parse(p[2])));
  }

  static String dayKey(int day) {
    final d = DateTime.fromMillisecondsSinceEpoch(day * 86400000, isUtc: true);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  static StreakStatus compute(Set<int> activeDays, int today) {
    if (activeDays.isEmpty) {
      return const StreakStatus(current: 0, best: 0, freezes: 0, activeToday: false, runStartDay: null);
    }
    final first = activeDays.reduce((a, b) => a < b ? a : b);
    var streak = 0, best = 0, tokens = 0, consecutive = 0;
    int? runStart;
    for (var d = first; d <= today; d++) {
      if (activeDays.contains(d)) {
        if (streak == 0) runStart = d;
        streak++;
        consecutive++;
        if (consecutive % freezeEvery == 0 && tokens < maxFreezes) tokens++;
      } else if (d == today) {
        // Not logged yet today: streak still alive.
      } else if (streak > 0 && tokens > 0) {
        tokens--;
        consecutive = 0;
      } else {
        streak = 0;
        consecutive = 0;
        tokens = 0;
        runStart = null;
      }
      if (streak > best) best = streak;
    }
    return StreakStatus(
      current: streak,
      best: best,
      freezes: tokens,
      activeToday: activeDays.contains(today),
      runStartDay: streak == 0 ? null : runStart,
    );
  }

  /// Longest run of consecutive months (yyyy*12+m) in [months].
  static int bestConsecutive(Iterable<int> months) {
    final sorted = months.toSet().toList()..sort();
    var best = 0, run = 0;
    int? prev;
    for (final m in sorted) {
      run = (prev != null && m == prev + 1) ? run + 1 : 1;
      if (run > best) best = run;
      prev = m;
    }
    return best;
  }
}

/// Snapshot used to evaluate achievements. Counts only — no amounts.
class GamificationStats {
  const GamificationStats({
    this.entries = 0,
    this.taggedEntries = 0,
    this.bestStreak = 0,
    this.budgets = 0,
    this.budgetsKept = 0,
    this.goals = 0,
    this.goalsCompleted = 0,
    this.monthsSaved = 0,
    this.bestSavingsRun = 0,
    this.backups = 0,
  });

  final int entries;
  final int taggedEntries;
  final int bestStreak;
  final int budgets;
  final int budgetsKept;
  final int goals;
  final int goalsCompleted;
  final int monthsSaved;
  final int bestSavingsRun;
  final int backups;
}

class AchievementDef {
  const AchievementDef({
    required this.code,
    required this.title,
    required this.description,
    required this.icon,
    required this.xp,
    required this.target,
    required this.progress,
    this.version = 1,
  });

  final String code;
  final String title;
  final String description;

  /// Material icon key (mapped in presentation).
  final String icon;
  final int xp;
  final int target;
  final int Function(GamificationStats s) progress;
  final int version;

  bool unlockedBy(GamificationStats s) => progress(s) >= target;
}

abstract final class Achievements {
  static final all = <AchievementDef>[
    AchievementDef(code: 'first_entry', title: 'Langkah Pertama', description: 'Catat transaksi pertamamu.',
        icon: 'flag', xp: 20, target: 1, progress: (s) => s.entries),
    AchievementDef(code: 'entries_50', title: 'Pencatat Rajin', description: 'Catat 50 transaksi.',
        icon: 'edit_note', xp: 50, target: 50, progress: (s) => s.entries),
    AchievementDef(code: 'entries_250', title: 'Arsiparis', description: 'Catat 250 transaksi.',
        icon: 'inventory', xp: 120, target: 250, progress: (s) => s.entries),
    AchievementDef(code: 'reflective_10', title: 'Reflektif', description: 'Beri tag pada 10 transaksi.',
        icon: 'sell', xp: 30, target: 10, progress: (s) => s.taggedEntries),
    AchievementDef(code: 'streak_7', title: 'Seminggu Konsisten', description: 'Streak pencatatan 7 hari.',
        icon: 'local_fire_department', xp: 50, target: 7, progress: (s) => s.bestStreak),
    AchievementDef(code: 'streak_30', title: 'Sebulan Penuh', description: 'Streak pencatatan 30 hari.',
        icon: 'whatshot', xp: 150, target: 30, progress: (s) => s.bestStreak),
    AchievementDef(code: 'streak_100', title: 'Seratus Hari', description: 'Streak pencatatan 100 hari.',
        icon: 'military_tech', xp: 300, target: 100, progress: (s) => s.bestStreak),
    AchievementDef(code: 'first_budget', title: 'Perencana', description: 'Buat anggaran pertama.',
        icon: 'pie_chart', xp: 20, target: 1, progress: (s) => s.budgets),
    AchievementDef(code: 'budget_kept_3', title: 'Disiplin Anggaran', description: 'Jaga anggaran selama 3 periode.',
        icon: 'verified', xp: 80, target: 3, progress: (s) => s.budgetsKept),
    AchievementDef(code: 'first_goal', title: 'Punya Tujuan', description: 'Buat target tabungan pertama.',
        icon: 'savings', xp: 20, target: 1, progress: (s) => s.goals),
    AchievementDef(code: 'goal_done_1', title: 'Target Tercapai', description: 'Selesaikan 1 target.',
        icon: 'emoji_events', xp: 50, target: 1, progress: (s) => s.goalsCompleted),
    AchievementDef(code: 'goal_done_3', title: 'Pemburu Target', description: 'Selesaikan 3 target.',
        icon: 'workspace_premium', xp: 120, target: 3, progress: (s) => s.goalsCompleted),
    AchievementDef(code: 'saver_1', title: 'Bulan Surplus', description: 'Tutup satu bulan dengan pemasukan > pengeluaran.',
        icon: 'trending_up', xp: 30, target: 1, progress: (s) => s.monthsSaved),
    AchievementDef(code: 'saver_run_3', title: 'Tiga Bulan Surplus', description: 'Surplus 3 bulan berturut-turut.',
        icon: 'stacked_line_chart', xp: 100, target: 3, progress: (s) => s.bestSavingsRun),
    AchievementDef(code: 'backup_1', title: 'Aman Terkendali', description: 'Buat backup terenkripsi pertama.',
        icon: 'shield', xp: 30, target: 1, progress: (s) => s.backups),
  ];

  static AchievementDef? byCode(String code) => all.where((a) => a.code == code).firstOrNull;
}
