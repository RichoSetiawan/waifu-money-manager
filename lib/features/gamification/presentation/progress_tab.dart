import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/time/time_zones.dart';
import '../data/gamification_repository.dart';
import '../domain/gamification_rules.dart';

const _achievementIcons = <String, IconData>{
  'flag': Icons.flag,
  'edit_note': Icons.edit_note,
  'inventory': Icons.inventory_2,
  'sell': Icons.sell,
  'local_fire_department': Icons.local_fire_department,
  'whatshot': Icons.whatshot,
  'military_tech': Icons.military_tech,
  'pie_chart': Icons.pie_chart,
  'verified': Icons.verified,
  'savings': Icons.savings,
  'emoji_events': Icons.emoji_events,
  'workspace_premium': Icons.workspace_premium,
  'trending_up': Icons.trending_up,
  'stacked_line_chart': Icons.stacked_line_chart,
  'shield': Icons.shield,
};

class ProgressTab extends ConsumerWidget {
  const ProgressTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(gamificationEnabledProvider).asData?.value ?? true;
    if (!enabled) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.videogame_asset_off, size: 48),
            const SizedBox(height: 8),
            const Text('Gamification dinonaktifkan', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Text('Ledger, anggaran, dan target tetap berjalan normal.', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => ref.read(gamificationServiceProvider).setEnabled(true),
              child: const Text('Aktifkan'),
            ),
          ]),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      children: const [
        LevelCard(),
        SizedBox(height: 12),
        StreakCard(),
        SizedBox(height: 16),
        _AchievementsGrid(),
        SizedBox(height: 16),
        _XpHistory(),
      ],
    );
  }
}

class LevelCard extends ConsumerWidget {
  const LevelCard({super.key, this.dense = false});
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(levelInfoProvider);
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Card(
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: EdgeInsets.all(dense ? 12 : 16),
        child: Row(children: [
          CircleAvatar(
            radius: dense ? 20 : 26,
            backgroundColor: scheme.tertiary,
            child: Text('${info.level}',
                style: TextStyle(color: scheme.onTertiary, fontWeight: FontWeight.w800, fontSize: dense ? 16 : 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Level ${info.level} · ${LevelPolicy.title(info.level)}',
                  style: t.titleSmall?.copyWith(color: scheme.onTertiaryContainer, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: info.ratio,
                  minHeight: 8,
                  color: scheme.tertiary,
                  backgroundColor: scheme.onTertiaryContainer.withValues(alpha: 0.12),
                ),
              ),
              const SizedBox(height: 4),
              Text('${info.xpIntoLevel} / ${info.xpForNext} XP · total ${info.totalXp} XP',
                  style: t.bodySmall?.copyWith(color: scheme.onTertiaryContainer)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class StreakCard extends ConsumerWidget {
  const StreakCard({super.key, this.dense = false});
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(streakStatusProvider);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final fire = s.current > 0 ? Colors.deepOrange : scheme.outline;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(dense ? 12 : 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.local_fire_department, color: fire, size: dense ? 28 : 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Streak ${s.current} hari', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(
                  [
                    'Terbaik ${s.best}',
                    if (s.freezes > 0) '❄ ${s.freezes} freeze',
                    s.activeToday ? 'hari ini ✓' : 'belum tercatat hari ini',
                  ].join(' · '),
                  style: t.bodySmall,
                ),
              ]),
            ),
          ]),
          if (!s.activeToday) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              OutlinedButton.icon(
                onPressed: () async {
                  await ref.read(gamificationServiceProvider).checkInNoSpend();
                  if (context.mounted) showInfo(context, 'Check-in tersimpan: hari ini tanpa transaksi.');
                },
                icon: const Icon(Icons.check),
                label: const Text('Hari ini tanpa transaksi'),
              ),
            ]),
          ],
          if (!dense) ...[
            const SizedBox(height: 8),
            Text(
              'Hari dihitung di zona waktu laporan. Mencatat transaksi atau konfirmasi "tanpa transaksi" '
              'menjaga streak. Tiap 7 hari berturut-turut memberi 1 freeze (maks. 2) yang otomatis menutup '
              'satu hari terlewat, misalnya saat libur.',
              style: t.bodySmall,
            ),
          ],
        ]),
      ),
    );
  }
}

class _AchievementsGrid extends ConsumerWidget {
  const _AchievementsGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlocked = ref.watch(unlockedAchievementsProvider).asData?.value ?? const <String, DateTime>{};
    final stats = ref.watch(_statsProvider).asData?.value ?? const GamificationStats();
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Achievement (${unlocked.length}/${Achievements.all.length})', style: t.titleMedium),
      const SizedBox(height: 8),
      LayoutBuilder(builder: (context, c) {
        final cols = (c.maxWidth / 170).floor().clamp(2, 5);
        final w = (c.maxWidth - (cols - 1) * 8) / cols;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final a in Achievements.all)
            SizedBox(
              width: w,
              child: Builder(builder: (context) {
                final at = unlocked[a.code];
                final p = a.progress(stats).clamp(0, a.target);
                return Card(
                  margin: EdgeInsets.zero,
                  color: at != null ? scheme.secondaryContainer : null,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(_achievementIcons[a.icon] ?? Icons.star,
                            color: at != null ? Colors.amber.shade700 : scheme.outline),
                        const Spacer(),
                        Text('+${a.xp} XP', style: t.labelSmall),
                      ]),
                      const SizedBox(height: 6),
                      Text(a.title, style: t.labelLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(a.description, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      if (at != null)
                        Text('Terbuka ${formatDate(at, tz)}', style: t.labelSmall)
                      else ...[
                        LinearProgressIndicator(value: a.target == 0 ? 0 : p / a.target, minHeight: 4),
                        const SizedBox(height: 2),
                        Text('$p / ${a.target}', style: t.labelSmall),
                      ],
                    ]),
                  ),
                );
              }),
            ),
        ]);
      }),
    ]);
  }
}

/// Recomputed whenever XP or check-ins change.
final _statsProvider = FutureProvider<GamificationStats>((ref) async {
  ref.watch(totalXpProvider);
  ref.watch(activeDaysProvider);
  ref.watch(goalProgressProvider);
  ref.watch(budgetUsageProvider);
  return ref.read(gamificationRepositoryProvider).stats();
});

class _XpHistory extends ConsumerWidget {
  const _XpHistory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(xpHistoryProvider).asData?.value ?? const <XpEntry>[];
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Riwayat XP', style: Theme.of(context).textTheme.titleMedium),
      const Text('XP diberikan untuk kebiasaan, bukan besar uang yang dibelanjakan.', style: TextStyle(fontSize: 12)),
      if (list.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('Belum ada XP. Catat transaksi pertamamu!')),
      for (final e in list.take(50))
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(e.reason),
          subtitle: Text('${formatDate(e.createdAtUtc, tz)} ${formatTime(e.createdAtUtc, tz)}'),
          trailing: Text(
            '${e.xpDelta >= 0 ? '+' : ''}${e.xpDelta} XP',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: e.xpDelta >= 0 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.error,
            ),
          ),
        ),
    ]);
  }
}
