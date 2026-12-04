import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../domain/ledger_transaction.dart';

Future<void> showTransactionDetail(BuildContext context, LedgerEntry entry) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DetailSheet(entry: entry),
    );

class _DetailSheet extends ConsumerWidget {
  const _DetailSheet({required this.entry});
  final LedgerEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryByIdProvider);
    final accounts = ref.watch(accountNamesProvider).asData?.value ?? const {};
    final t = Theme.of(context).textTheme;
    final voided = entry.status == TransactionStatus.voided;

    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 120, child: Text(label, style: t.bodyMedium?.copyWith(color: Theme.of(context).hintColor))),
            Expanded(child: Text(value, style: t.bodyMedium)),
          ]),
        );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.type.label, style: t.labelLarge?.copyWith(color: typeColor(context, entry.type))),
            const SizedBox(height: 4),
            Text(signedAmount(entry),
                style: t.headlineMedium?.copyWith(decoration: voided ? TextDecoration.lineThrough : null)),
            const SizedBox(height: 16),
            row('Tanggal', '${formatDate(entry.occurredAtUtc, entry.timezoneId)} ${formatTime(entry.occurredAtUtc, entry.timezoneId)}'),
            row(entry.type == TransactionType.transfer ? 'Dari' : 'Akun', accounts[entry.accountId] ?? '?'),
            if (entry.counterAccountId != null) row('Ke', accounts[entry.counterAccountId] ?? '?'),
            if (entry.merchant != null) row('Merchant', entry.merchant!),
            for (final s in entry.splits)
              row('Kategori',
                  '${categories[s.categoryId]?.name ?? '?'}${entry.splits.length > 1 ? ' · ${formatMoney(s.amountMinor, entry.currencyCode)}' : ''}'),
            if (entry.tags.isNotEmpty) row('Tag', entry.tags.map((e) => '#$e').join(' ')),
            if (entry.note != null) row('Catatan', entry.note!),
            row('Status', switch (entry.status) {
              TransactionStatus.posted => 'Tercatat',
              TransactionStatus.voided => 'Dibatalkan',
              TransactionStatus.draft => 'Draft',
            }),
            const SizedBox(height: 16),
            if (entry.status == TransactionStatus.posted)
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.block),
                  label: const Text('Batalkan transaksi'),
                  onPressed: () => _confirmVoid(context, ref),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmVoid(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Batalkan transaksi?'),
        content: const Text(
            'Transaksi tetap tersimpan untuk riwayat audit, tetapi tidak lagi dihitung di saldo dan laporan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Tidak')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Batalkan')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(ledgerServiceProvider).voidTransaction(entry.id);
      if (context.mounted) Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(
          content: Text('Transaksi dibatalkan.'), behavior: SnackBarBehavior.floating));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}
