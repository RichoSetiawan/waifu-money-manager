import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../app/hide_balances_button.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/time/report_period.dart';
import '../../../core/time/time_zones.dart';
import '../../accounts/domain/account.dart';
import '../../ledger/domain/ledger_transaction.dart';
import '../../budgets/presentation/budgets_tab.dart';
import '../../gamification/presentation/progress_tab.dart';
import '../../goals/presentation/goals_tab.dart';
import '../../reports/presentation/report_widgets.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    final period = ReportPeriod.monthOf(DateTime.now().toUtc(), tz);
    final balances = ref.watch(accountBalancesProvider);
    final t = Theme.of(context).textTheme;
    final wall = TimeZones.toWallClock(DateTime.now().toUtc(), tz);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        balances.when(
          loading: () => const SizedBox(height: 120, child: Center(child: CircularProgressIndicator())),
          error: (e, _) => const Text('Gagal memuat saldo.'),
          data: (list) => _NetWorthCard(balances: list),
        ),
        const SizedBox(height: 12),
        const _ProgressStrip(),
        const SizedBox(height: 4),
        CashFlowCard(period: period, title: '${monthsLong[wall.month - 1]} ${wall.year}'),
        const _PlanningSummary(),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Pengeluaran terbesar bulan ini', style: t.titleMedium),
              const SizedBox(height: 8),
              CategoryBreakdown(period: period, type: TransactionType.expense, limit: 5),
            ]),
          ),
        ),
      ],
    );
  }
}

class _NetWorthCard extends ConsumerWidget {
  const _NetWorthCard({required this.balances});
  final List<AccountBalance> balances;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hideBalancesProvider).asData?.value ?? false;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    // Totals are per currency; v1 has no FX conversion (TDD §5.1 rule 4).
    final totals = <String, int>{};
    for (final b in balances) {
      totals[b.account.currencyCode] = (totals[b.account.currencyCode] ?? 0) + b.balanceMinor;
    }
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Total saldo', style: t.labelLarge?.copyWith(color: scheme.onPrimaryContainer))),
            HideBalancesButton(color: scheme.onPrimaryContainer),
          ]),
          if (totals.isEmpty)
            Text(formatMoneyMasked(hidden, 0), style: t.headlineMedium?.copyWith(color: scheme.onPrimaryContainer))
          else
            for (final e in totals.entries)
              Text(formatMoneyMasked(hidden, e.value, e.key),
                  style: t.headlineMedium?.copyWith(
                      color: scheme.onPrimaryContainer, fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(height: 12),
          if (balances.isEmpty)
            Text('Belum ada akun. Tambahkan dompet/rekening di tab Akun.',
                style: t.bodyMedium?.copyWith(color: scheme.onPrimaryContainer))
          else
            for (final b in balances)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Expanded(
                    child: Text('${b.account.name} · ${b.account.type.label}',
                        style: t.bodyMedium?.copyWith(color: scheme.onPrimaryContainer), overflow: TextOverflow.ellipsis),
                  ),
                  Text(formatMoneyMasked(hidden, b.balanceMinor, b.account.currencyCode),
                      style: t.bodyMedium?.copyWith(
                          color: scheme.onPrimaryContainer, fontFeatures: const [FontFeature.tabularFigures()])),
                ]),
              ),
        ]),
      ),
    );
  }
}

/// Level + streak, hidden when gamification is off.
class _ProgressStrip extends ConsumerWidget {
  const _ProgressStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(ref.watch(gamificationEnabledProvider).asData?.value ?? true)) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 560) {
        return const Column(children: [LevelCard(dense: true), StreakCard(dense: true)]);
      }
      return const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: LevelCard(dense: true)),
        SizedBox(width: 8),
        Expanded(child: StreakCard(dense: true)),
      ]);
    });
  }
}

/// Budgets closest to their limit and the nearest goals.
class _PlanningSummary extends ConsumerWidget {
  const _PlanningSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = [...?ref.watch(budgetUsageProvider).asData?.value]..sort((a, b) => b.ratio.compareTo(a.ratio));
    final goals = [
      for (final g in ref.watch(goalProgressProvider).asData?.value ?? const [])
        if (g.goal.isActive && g.goal.completedAtUtc == null) g,
    ]..sort((a, b) => b.ratio.compareTo(a.ratio));
    if (budgets.isEmpty && goals.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (budgets.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Anggaran', style: t.titleMedium)),
              for (final u in budgets.take(3)) BudgetCard(usage: u, compact: true),
            ],
            if (goals.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Target', style: t.titleMedium)),
              for (final g in goals.take(2)) GoalCard(progress: g, compact: true),
            ],
          ]),
        ),
      ),
    );
  }
}
