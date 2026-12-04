import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/money_input.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money_format.dart';
import '../domain/account.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(allAccountBalancesProvider);
    return all.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => const Center(child: Text('Gagal memuat akun.')),
      data: (list) => ListView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              Expanded(child: Text('Akun & dompet', style: Theme.of(context).textTheme.titleMedium)),
              FilledButton.tonalIcon(
                onPressed: () => showAccountDialog(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Akun baru'),
              ),
            ]),
          ),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Belum ada akun. Mulai dengan dompet tunai atau rekening bank utama.'),
            ),
          for (final b in list) _AccountTile(balance: b),
        ],
      ),
    );
  }
}

class _AccountTile extends ConsumerWidget {
  const _AccountTile({required this.balance});
  final AccountBalance balance;

  IconData get _icon => switch (balance.account.type) {
        AccountType.cash => Icons.payments,
        AccountType.bank => Icons.account_balance,
        AccountType.eWallet => Icons.account_balance_wallet,
        AccountType.savings => Icons.savings,
        AccountType.other => Icons.wallet,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = balance.account;
    final hidden = ref.watch(hideBalancesProvider).asData?.value ?? false;
    return ListTile(
      enabled: !a.isArchived,
      leading: CircleAvatar(child: Icon(_icon)),
      title: Text(a.name),
      subtitle: Text('${a.type.label} · ${a.currencyCode}${a.isArchived ? ' · Diarsipkan' : ''}'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(formatMoneyMasked(hidden, balance.balanceMinor, a.currencyCode),
            style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
        PopupMenuButton<String>(
          onSelected: (v) async {
            final svc = ref.read(ledgerServiceProvider);
            try {
              switch (v) {
                case 'rename':
                  final name = await _askText(context, 'Ganti nama akun', a.name);
                  if (name != null) await svc.renameAccount(a.id, name);
                case 'opening':
                  final cur = Currencies.tryOf(a.currencyCode) ?? Currencies.idr;
                  final raw = await _askText(context, 'Saldo awal', MoneyFormat.format(a.openingBalanceMinor, cur, withSymbol: false),
                      numeric: true);
                  if (raw != null) {
                    final v = MoneyFormat.tryParse(raw, cur);
                    if (v == null) {
                      if (context.mounted) showInfo(context, 'Nominal tidak valid.');
                    } else {
                      await svc.setOpeningBalance(a.id, v);
                    }
                  }
                case 'archive':
                  await svc.setAccountArchived(a.id, !a.isArchived);
              }
            } catch (e) {
              if (context.mounted) showError(context, e);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'rename', child: Text('Ganti nama')),
            const PopupMenuItem(value: 'opening', child: Text('Ubah saldo awal')),
            PopupMenuItem(value: 'archive', child: Text(a.isArchived ? 'Aktifkan lagi' : 'Arsipkan')),
          ],
        ),
      ]),
    );
  }
}

Future<String?> _askText(BuildContext context, String title, String initial, {bool numeric = false}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : null,
        inputFormatters: numeric ? [MoneyInputFormatter()] : null,
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Simpan')),
      ],
    ),
  ).whenComplete(c.dispose);
}

Future<void> showAccountDialog(BuildContext context, WidgetRef ref) async {
  await showDialog<void>(context: context, builder: (_) => const _NewAccountDialog());
}

class _NewAccountDialog extends ConsumerStatefulWidget {
  const _NewAccountDialog();

  @override
  ConsumerState<_NewAccountDialog> createState() => _NewAccountDialogState();
}

class _NewAccountDialogState extends ConsumerState<_NewAccountDialog> {
  final _name = TextEditingController();
  final _opening = TextEditingController();
  AccountType _type = AccountType.cash;
  Currency _currency = Currencies.idr;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final opening = _opening.text.trim().isEmpty ? 0 : MoneyFormat.tryParse(_opening.text, _currency);
    if (opening == null) {
      setState(() => _error = 'Saldo awal tidak valid.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(ledgerServiceProvider).createAccount(
            name: _name.text,
            type: _type,
            currencyCode: _currency.code,
            openingBalanceMinor: opening,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Scrollable: with the keyboard open the dialog gets short, and the
    // buttons must not cover the opening-balance field.
    return AlertDialog(
      scrollable: true,
      title: const Text('Akun baru'),
      content: SizedBox(
        width: 400,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama (mis. Dompet, BCA, GoPay)'),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in AccountType.values)
              ChoiceChip(label: Text(t.label), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            DropdownButton<Currency>(
              value: _currency,
              items: [for (final c in Currencies.all) DropdownMenuItem(value: c, child: Text(c.code))],
              onChanged: (c) => setState(() => _currency = c ?? Currencies.idr),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _opening,
                keyboardType: TextInputType.numberWithOptions(decimal: _currency.exponent > 0),
                inputFormatters: [MoneyInputFormatter(decimals: _currency.exponent)],
                scrollPadding: const EdgeInsets.only(bottom: 96),
                decoration: InputDecoration(labelText: 'Saldo awal', errorText: _error),
              ),
            ),
          ]),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('Simpan')),
      ],
    );
  }
}
