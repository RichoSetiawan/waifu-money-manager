import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../app/theme.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/time/report_period.dart';
import '../../categories/presentation/category_style.dart';
import '../../ledger/domain/ledger_math.dart';
import '../../ledger/domain/ledger_transaction.dart';

class CashFlowCard extends ConsumerWidget {
  const CashFlowCard({super.key, required this.period, this.title});
  final ReportPeriod period;
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cf = ref.watch(cashFlowProvider(period));
    final hidden = ref.watch(hideBalancesProvider).asData?.value ?? false;
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: cf.when(
          loading: () => const SizedBox(height: 96, child: Center(child: CircularProgressIndicator())),
          error: (e, _) => const Text('Gagal memuat ringkasan.'),
          data: (CashFlow c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (title != null) Text(title!, style: t.titleMedium),
            if (title != null) const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _Metric(label: 'Pemasukan', value: formatMoneyMasked(hidden, c.incomeMinor), color: AegisTheme.income(context))),
              Expanded(child: _Metric(label: 'Pengeluaran', value: formatMoneyMasked(hidden, c.expenseMinor), color: AegisTheme.expense(context))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: _Metric(
                  label: 'Arus kas bersih',
                  value: formatMoneyMasked(hidden, c.netMinor),
                  color: c.netMinor >= 0 ? AegisTheme.income(context) : AegisTheme.expense(context),
                ),
              ),
              Expanded(child: _Metric(label: 'Rasio tabungan', value: formatPercent(c.savingRate))),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: t.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
      const SizedBox(height: 2),
      Text(value,
          style: t.titleMedium?.copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]),
          maxLines: 1,
          overflow: TextOverflow.ellipsis),
    ]);
  }
}

/// Horizontal bar breakdown per category, rolled up to parent categories.
class CategoryBreakdown extends ConsumerWidget {
  const CategoryBreakdown({super.key, required this.period, required this.type, this.limit});
  final ReportPeriod period;
  final TransactionType type;
  final int? limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(categoryTotalsProvider((period, type)));
    final cats = ref.watch(categoryByIdProvider);
    final hidden = ref.watch(hideBalancesProvider).asData?.value ?? false;
    return totals.when(
      loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      error: (e, _) => const Text('Gagal memuat kategori.'),
      data: (rows) {
        // Roll up children into their parent for the overview.
        final rolled = <String, int>{};
        for (final r in rows) {
          final c = cats[r.categoryId];
          final key = c?.parentId ?? r.categoryId;
          rolled[key] = (rolled[key] ?? 0) + r.totalMinor;
        }
        final sorted = rolled.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final shown = limit == null ? sorted : sorted.take(limit!).toList();
        if (shown.isEmpty) {
          return const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('Belum ada data pada periode ini.'));
        }
        final max = shown.first.value;
        final sum = sorted.fold<int>(0, (a, e) => a + e.value);
        return Column(children: [
          for (final e in shown)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                CategoryAvatar(iconKey: cats[e.key]?.iconKey ?? 'label', colorKey: cats[e.key]?.colorKey ?? 'grey', size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(cats[e.key]?.name ?? '?', overflow: TextOverflow.ellipsis)),
                      Text(formatMoneyMasked(hidden, e.value), style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
                    ]),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: max == 0 ? 0 : e.value / max,
                        minHeight: 6,
                        color: CategoryStyle.color(cats[e.key]?.colorKey ?? 'grey'),
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(formatPercent(sum == 0 ? null : e.value / sum), style: Theme.of(context).textTheme.bodySmall),
                  ]),
                ),
              ]),
            ),
        ]);
      },
    );
  }
}
