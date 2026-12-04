import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../categories/presentation/category_style.dart';
import '../domain/ledger_transaction.dart';
import 'transaction_detail_sheet.dart';

class TransactionTile extends ConsumerWidget {
  const TransactionTile({super.key, required this.entry});
  final LedgerEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryByIdProvider);
    final accountNames = ref.watch(accountNamesProvider).asData?.value ?? const {};
    final voided = entry.status == TransactionStatus.voided;

    final firstCat = entry.splits.isEmpty ? null : categories[entry.splits.first.categoryId];
    final title = entry.type == TransactionType.transfer
        ? 'Transfer'
        : (entry.merchant ??
            (entry.splits.length > 1 ? '${firstCat?.name ?? 'Kategori'} +${entry.splits.length - 1}' : firstCat?.name ?? '—'));

    final subtitle = entry.type == TransactionType.transfer
        ? '${accountNames[entry.accountId] ?? '?'} → ${accountNames[entry.counterAccountId] ?? '?'}'
        : [
            if (entry.merchant != null && firstCat != null) firstCat.name,
            accountNames[entry.accountId] ?? '?',
            formatTime(entry.occurredAtUtc, entry.timezoneId),
          ].join(' · ');

    final leading = entry.type == TransactionType.transfer || firstCat == null
        ? CircleAvatar(
            backgroundColor: typeColor(context, entry.type).withValues(alpha: 0.15),
            child: Icon(typeIcon(entry.type), color: typeColor(context, entry.type)),
          )
        : CategoryAvatar(iconKey: firstCat.iconKey, colorKey: firstCat.colorKey);

    final amountStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
          color: voided ? Theme.of(context).disabledColor : typeColor(context, entry.type),
          decoration: voided ? TextDecoration.lineThrough : null,
          fontFeatures: const [FontFeature.tabularFigures()],
        );

    return ListTile(
      leading: leading,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(voided ? 'Dibatalkan · $subtitle' : subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(signedAmount(entry), style: amountStyle),
      onTap: () => showTransactionDetail(context, entry),
    );
  }
}
