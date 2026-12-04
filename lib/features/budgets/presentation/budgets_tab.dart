import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/money_input.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/errors/failures.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money_format.dart';
import '../../../core/time/time_zones.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_style.dart';
import '../domain/budget.dart';

class BudgetsTab extends ConsumerWidget {
  const BudgetsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(budgetUsageProvider);
    return usage.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => const Center(child: Text('Gagal memuat anggaran.')),
      data: (list) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          if (list.isEmpty)
            const _Empty(
              icon: Icons.pie_chart_outline,
              title: 'Belum ada anggaran',
              body: 'Tetapkan batas pengeluaran per kategori. Kamu akan diberi tahu saat pemakaian '
                  'melewati 80%, 90%, dan 100% — sekali per ambang, bukan setiap transaksi.',
            ),
          for (final u in list) BudgetCard(usage: u),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: () => showBudgetDialog(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Anggaran baru'),
            ),
          ),
        ],
      ),
    );
  }
}

class BudgetCard extends ConsumerWidget {
  const BudgetCard({super.key, required this.usage, this.compact = false});
  final BudgetUsage usage;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = usage.budget;
    final cat = ref.watch(categoryByIdProvider)[b.categoryId];
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final pct = usage.percent;
    final color = pct >= 100
        ? scheme.error
        : pct >= (b.thresholds.isEmpty ? 80 : b.thresholds.first)
            ? Colors.orange.shade700
            : scheme.primary;
    final remaining = usage.remainingMinor;
    final end = usage.period.endUtc.subtract(const Duration(milliseconds: 1));

    final body = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CategoryAvatar(iconKey: cat?.iconKey ?? 'label', colorKey: cat?.colorKey ?? 'grey', size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cat?.name ?? 'Kategori', style: t.titleSmall, overflow: TextOverflow.ellipsis),
              Text('${b.periodKind.label} · s.d. ${formatDate(end, tz)}', style: t.bodySmall),
            ]),
          ),
          Text('$pct%', style: t.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: usage.ratio.clamp(0, 1).toDouble(),
            minHeight: 8,
            color: color,
            backgroundColor: color.withValues(alpha: 0.15),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Text('${formatMoney(usage.spentMinor, b.currencyCode)} dari ${formatMoney(b.limitMinor, b.currencyCode)}',
                style: t.bodySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
          Text(
            remaining >= 0
                ? 'Sisa ${formatMoney(remaining, b.currencyCode)}'
                : 'Lewat ${formatMoney(-remaining, b.currencyCode)}',
            style: t.bodySmall?.copyWith(color: remaining >= 0 ? null : scheme.error, fontWeight: FontWeight.w600),
          ),
        ]),
      ]),
    );

    if (compact) return body;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: () => _actions(context, ref), child: body),
    );
  }

  Future<void> _actions(BuildContext context, WidgetRef ref) async {
    final b = usage.budget;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.edit), title: const Text('Ubah batas & ambang'), onTap: () => Navigator.pop(c, 'edit')),
          ListTile(leading: const Icon(Icons.archive_outlined), title: const Text('Arsipkan'), onTap: () => Navigator.pop(c, 'archive')),
          ListTile(
            leading: Icon(Icons.delete_outline, color: Theme.of(c).colorScheme.error),
            title: const Text('Hapus anggaran'),
            subtitle: const Text('Transaksi tidak terpengaruh.'),
            onTap: () => Navigator.pop(c, 'delete'),
          ),
        ]),
      ),
    );
    if (!context.mounted || action == null) return;
    final svc = ref.read(budgetServiceProvider);
    try {
      switch (action) {
        case 'edit':
          await showBudgetDialog(context, ref, editing: b);
        case 'archive':
          await svc.setArchived(b.id, true);
        case 'delete':
          await svc.delete(b.id);
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

Future<void> showBudgetDialog(BuildContext context, WidgetRef ref, {Budget? editing}) async {
  final limit = TextEditingController(
      text: editing == null ? '' : MoneyFormat.format(editing.limitMinor, Currencies.idr, withSymbol: false));
  final thresholds = TextEditingController(text: (editing?.thresholds ?? BudgetPolicy.defaultThresholds).join(', '));
  String? categoryId = editing?.categoryId;
  var kind = editing?.periodKind ?? BudgetPeriodKind.month;
  String? error;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        return AlertDialog(
          title: Text(editing == null ? 'Anggaran baru' : 'Ubah anggaran'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (editing == null) ...[
                  Consumer(builder: (ctx, ref, _) {
                    final cats = ref.watch(activeCategoriesProvider(CategoryKind.expense)).asData?.value ??
                        const <Category>[];
                    return DropdownButtonFormField<String>(
                      initialValue: categoryId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: [
                        for (final c in cats)
                          DropdownMenuItem(
                            value: c.id,
                            child: CategoryLabel(
                              category: c,
                              parentName: cats.where((p) => p.id == c.parentId).firstOrNull?.name,
                              avatarSize: 22,
                            ),
                          ),
                      ],
                      onChanged: (v) => setLocal(() => categoryId = v),
                    );
                  }),
                  const SizedBox(height: 4),
                  const Text('Anggaran kategori induk mencakup semua subkategorinya.', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 12),
                  SegmentedButton<BudgetPeriodKind>(
                    segments: [for (final k in BudgetPeriodKind.values) ButtonSegment(value: k, label: Text(k.label))],
                    selected: {kind},
                    onSelectionChanged: (s) => setLocal(() => kind = s.first),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: limit,
                  autofocus: editing != null,
                  keyboardType: TextInputType.number,
                  inputFormatters: [MoneyInputFormatter()],
                  decoration: const InputDecoration(labelText: 'Batas per periode', prefixText: 'Rp '),
                  onChanged: (_) => setLocal(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: thresholds,
                  decoration: const InputDecoration(
                    labelText: 'Ambang peringatan (%)',
                    helperText: 'Pisahkan dengan koma, mis. 80, 90, 100',
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                ],
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                final amount = MoneyFormat.tryParse(limit.text, Currencies.idr);
                final ts = [
                  for (final part in thresholds.text.split(RegExp(r'[,\s]+')))
                    if (part.trim().isNotEmpty) int.tryParse(part.replaceAll('%', '').trim()) ?? -1,
                ];
                if (editing == null && categoryId == null) {
                  setLocal(() => error = 'Pilih kategori.');
                  return;
                }
                if (amount == null || amount <= 0) {
                  setLocal(() => error = 'Masukkan batas yang valid.');
                  return;
                }
                try {
                  final svc = ref.read(budgetServiceProvider);
                  if (editing == null) {
                    await svc.create(categoryId: categoryId!, periodKind: kind, limitMinor: amount, thresholds: ts);
                  } else {
                    await svc.update(editing.id, limitMinor: amount, thresholds: ts);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  setLocal(() => error = e is AppFailure ? e.message : 'Gagal menyimpan.');
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    ),
  );
  limit.dispose();
  thresholds.dispose();
  if (ok == true && context.mounted) showInfo(context, 'Anggaran disimpan.');
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(body, textAlign: TextAlign.center),
        ]),
      );
}
