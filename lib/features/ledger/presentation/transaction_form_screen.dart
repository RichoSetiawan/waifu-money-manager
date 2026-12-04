import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/money_input.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/errors/failures.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money_format.dart';
import '../../../core/time/time_zones.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_style.dart';
import '../../receipts/presentation/receipt_scan_flow.dart';
import '../domain/ledger_transaction.dart';

Future<void> openTransactionForm(BuildContext context, {TransactionType initialType = TransactionType.expense}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => TransactionFormScreen(initialType: initialType),
    ));

class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({super.key, this.initialType = TransactionType.expense});
  final TransactionType initialType;

  @override
  ConsumerState<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _SplitRow {
  _SplitRow();
  String? categoryId;
  final amount = TextEditingController();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  late TransactionType _type = widget.initialType;
  final _amount = TextEditingController();
  final _merchant = TextEditingController();
  final _note = TextEditingController();
  final _customTag = TextEditingController();
  String? _accountId;
  String? _counterAccountId;
  String? _categoryId;
  bool _splitMode = false;
  final List<_SplitRow> _rows = [_SplitRow(), _SplitRow()];
  final Set<String> _tags = {};
  DateTime? _date; // local wall-clock date
  TimeOfDay? _time;
  bool _saving = false;
  List<ValidationIssue> _issues = const [];

  @override
  void dispose() {
    _amount.dispose();
    _merchant.dispose();
    _note.dispose();
    _customTag.dispose();
    for (final r in _rows) {
      r.amount.dispose();
    }
    super.dispose();
  }

  CategoryKind get _kind => _type == TransactionType.income ? CategoryKind.income : CategoryKind.expense;

  /// Pre-fills the form from a scanned receipt. Nothing is saved until
  /// the user presses Simpan (TDD §10.2 step 6).
  Future<void> _scanReceipt(List<Category> categories, Currency currency) async {
    final r = await scanReceiptFlow(context, ref);
    if (r == null || !mounted) return;
    setState(() {
      if (_type != TransactionType.expense) {
        _type = TransactionType.expense;
        _categoryId = null;
      }
      if (r.totalMinor != null) _amount.text = MoneyFormat.format(r.totalMinor!, currency, withSymbol: false);
      if (r.merchant != null) _merchant.text = r.merchant!;
      if (r.date != null) {
        _date = DateTime(r.date!.year, r.date!.month, r.date!.day);
        if (r.date!.hour != null) _time = TimeOfDay(hour: r.date!.hour!, minute: r.date!.minute ?? 0);
      }
      if (!_splitMode && _categoryId == null && r.categoryId != null) {
        _categoryId = r.categoryId;
      }
      _issues = const [];
    });
    showInfo(context, 'Data struk dimasukkan. Periksa lalu tekan Simpan.');
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(activeAccountsProvider).asData?.value ?? const <Account>[];
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    final categories = _type == TransactionType.transfer
        ? const <Category>[]
        : ref.watch(activeCategoriesProvider(_kind)).asData?.value ?? const <Category>[];

    _accountId ??= accounts.isEmpty ? null : accounts.first.id;
    if (_accountId != null && !accounts.any((a) => a.id == _accountId)) _accountId = null;
    final account = accounts.where((a) => a.id == _accountId).firstOrNull;
    final currency = Currencies.tryOf(account?.currencyCode ?? 'IDR') ?? Currencies.idr;

    final now = TimeZones.toWallClock(DateTime.now().toUtc(), tz);
    final date = _date ?? DateTime(now.year, now.month, now.day);
    final time = _time ?? TimeOfDay(hour: now.hour, minute: now.minute);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catat transaksi'),
        actions: [
          IconButton(
            tooltip: 'Scan struk',
            icon: const Icon(Icons.document_scanner_outlined),
            onPressed: _saving || accounts.isEmpty ? null : () => _scanReceipt(categories, currency),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _saving || accounts.isEmpty ? null : () => _save(accounts, tz, date, time, currency),
              child: _saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Simpan'),
            ),
          ),
        ],
      ),
      body: accounts.isEmpty
          ? const _NoAccounts()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SegmentedButton<TransactionType>(
                      // No check mark and a scale-down label: "Pengeluaran"
                      // must fit on one line on small phones.
                      showSelectedIcon: false,
                      segments: [
                        for (final t in TransactionType.values)
                          ButtonSegment(
                            value: t,
                            icon: Icon(typeIcon(t), size: 18),
                            label: FittedBox(fit: BoxFit.scaleDown, child: Text(t.label, maxLines: 1)),
                          ),
                      ],
                      selected: {_type},
                      onSelectionChanged: (s) => setState(() {
                        _type = s.first;
                        _categoryId = null;
                        for (final r in _rows) {
                          r.categoryId = null;
                        }
                        _issues = const [];
                      }),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _amount,
                      autofocus: true,
                      keyboardType: TextInputType.numberWithOptions(decimal: currency.exponent > 0),
                      inputFormatters: [MoneyInputFormatter(decimals: currency.exponent)],
                      style: Theme.of(context).textTheme.headlineSmall,
                      decoration: InputDecoration(
                        labelText: 'Nominal',
                        prefixText: '${currency.symbol} ',
                        errorText: _issueFor('amount'),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),
                    _Picker<String>(
                      label: _type == TransactionType.transfer ? 'Dari akun' : 'Akun',
                      value: _accountId,
                      errorText: _issueFor('account') ?? _issueFor('currency'),
                      items: {for (final a in accounts) a.id: '${a.name} (${a.currencyCode})'},
                      onChanged: (v) => setState(() => _accountId = v),
                    ),
                    if (_type == TransactionType.transfer) ...[
                      const SizedBox(height: 16),
                      _Picker<String>(
                        label: 'Ke akun',
                        value: _counterAccountId,
                        errorText: _issueFor('counterAccount'),
                        items: {
                          for (final a in accounts.where((a) => a.id != _accountId)) a.id: '${a.name} (${a.currencyCode})'
                        },
                        onChanged: (v) => setState(() => _counterAccountId = v),
                      ),
                    ] else ...[
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Rincian beberapa kategori'),
                        subtitle: const Text('Bagi satu transaksi ke beberapa kategori'),
                        value: _splitMode,
                        onChanged: (v) => setState(() => _splitMode = v),
                      ),
                      if (!_splitMode)
                        _CategoryPicker(
                          categories: categories,
                          value: _categoryId,
                          errorText: _issueFor('splits'),
                          onChanged: (v) => setState(() => _categoryId = v),
                        )
                      else
                        _buildSplitRows(categories, currency),
                    ],
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today, size: 18),
                          // One line on small phones: shrink rather than wrap.
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('${date.day} ${monthsLong[date.month - 1]} ${date.year}', maxLines: 1),
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: date,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(now.year + 1, 12, 31),
                            );
                            if (picked != null) setState(() => _date = picked);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.schedule, size: 18),
                          label: FittedBox(fit: BoxFit.scaleDown, child: Text(time.format(context), maxLines: 1)),
                          onPressed: () async {
                            final picked = await showTimePicker(context: context, initialTime: time);
                            if (picked != null) setState(() => _time = picked);
                          },
                        ),
                      ),
                    ]),
                    if (_type != TransactionType.transfer) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _merchant,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(labelText: 'Merchant / toko (opsional)', errorText: _issueFor('merchant')),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: _note,
                      maxLines: 2,
                      decoration: InputDecoration(labelText: 'Catatan (opsional)', errorText: _issueFor('note')),
                    ),
                    const SizedBox(height: 16),
                    _buildTags(),
                    if (_issues.any((i) => i.field == null || i.field == 'timezone')) ...[
                      const SizedBox(height: 12),
                      for (final i in _issues.where((i) => i.field == null || i.field == 'timezone'))
                        Text(i.message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSplitRows(List<Category> categories, Currency currency) {
    final total = MoneyFormat.tryParse(_amount.text, currency) ?? 0;
    var allocated = 0;
    for (final r in _rows) {
      allocated += MoneyFormat.tryParse(r.amount.text, currency) ?? 0;
    }
    final remaining = total - allocated;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _rows.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                flex: 3,
                child: _CategoryPicker(
                  categories: categories,
                  value: _rows[i].categoryId,
                  onChanged: (v) => setState(() => _rows[i].categoryId = v),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _rows[i].amount,
                  keyboardType: TextInputType.numberWithOptions(decimal: currency.exponent > 0),
                  inputFormatters: [MoneyInputFormatter(decimals: currency.exponent)],
                  decoration: const InputDecoration(labelText: 'Nominal'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              IconButton(
                tooltip: 'Hapus baris',
                onPressed: _rows.length <= 1
                    ? null
                    : () => setState(() {
                          _rows.removeAt(i).amount.dispose();
                        }),
                icon: const Icon(Icons.remove_circle_outline),
              ),
            ]),
          ),
        Row(children: [
          TextButton.icon(
            onPressed: () => setState(() => _rows.add(_SplitRow())),
            icon: const Icon(Icons.add),
            label: const Text('Tambah kategori'),
          ),
          const Spacer(),
          Text(
            remaining == 0 ? 'Seimbang ✓' : 'Sisa: ${MoneyFormat.format(remaining, currency)}',
            style: TextStyle(
                color: remaining == 0 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.error),
          ),
        ]),
        if (_issueFor('splits') != null)
          Text(_issueFor('splits')!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ],
    );
  }

  Widget _buildTags() {
    final all = {...TagPolicy.suggested, ..._tags};
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Tag', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final t in all)
          FilterChip(
            label: Text('#$t'),
            selected: _tags.contains(t),
            onSelected: (s) => setState(() => s ? _tags.add(t) : _tags.remove(t)),
          ),
        SizedBox(
          width: 160,
          child: TextField(
            controller: _customTag,
            decoration: const InputDecoration(isDense: true, hintText: '+ tag baru'),
            onSubmitted: (v) => setState(() {
              _tags.addAll(TagPolicy.normalize([v]));
              _customTag.clear();
            }),
          ),
        ),
      ]),
    ]);
  }

  String? _issueFor(String field) {
    final i = _issues.where((i) => i.field == field);
    return i.isEmpty ? null : i.map((e) => e.message).toSet().join('\n');
  }

  Future<void> _save(List<Account> accounts, String tz, DateTime date, TimeOfDay time, Currency currency) async {
    final amount = MoneyFormat.tryParse(_amount.text, currency);
    final local = <ValidationIssue>[];
    if (amount == null) {
      local.add(const ValidationIssue('amount_invalid', 'Masukkan nominal yang valid.', field: 'amount'));
    }
    final splits = <SplitLine>[];
    if (_type != TransactionType.transfer) {
      if (_splitMode) {
        for (final r in _rows) {
          final v = MoneyFormat.tryParse(r.amount.text, currency);
          if (r.categoryId == null && r.amount.text.isEmpty) continue; // blank row
          if (r.categoryId == null || v == null) {
            local.add(const ValidationIssue(
                'split_row_incomplete', 'Lengkapi kategori dan nominal setiap baris.', field: 'splits'));
            continue;
          }
          splits.add(SplitLine(categoryId: r.categoryId!, amountMinor: v));
        }
      } else if (_categoryId != null && amount != null) {
        splits.add(SplitLine(categoryId: _categoryId!, amountMinor: amount));
      } else if (_categoryId == null) {
        local.add(const ValidationIssue('splits_missing', 'Pilih kategori.', field: 'splits'));
      }
    }
    if (_accountId == null) {
      local.add(const ValidationIssue('account_missing', 'Pilih akun.', field: 'account'));
    }
    if (local.isNotEmpty) {
      setState(() => _issues = local);
      return;
    }

    final draft = TransactionDraft(
      type: _type,
      amountMinor: amount!,
      currencyCode: currency.code,
      accountId: _accountId!,
      counterAccountId: _type == TransactionType.transfer ? _counterAccountId : null,
      occurredAtUtc: TimeZones.fromWallClock(tz, date.year, date.month, date.day, time.hour, time.minute),
      timezoneId: tz,
      merchant: _type == TransactionType.transfer ? null : _merchant.text,
      note: _note.text,
      splits: splits,
      tags: _tags.toList(),
    );

    setState(() {
      _saving = true;
      _issues = const [];
    });
    try {
      await ref.read(ledgerServiceProvider).post(draft);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('${_type.label} ${formatMoney(amount, currency.code)} tercatat.'),
      ));
    } on ValidationFailure catch (f) {
      setState(() => _issues = f.issues);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _Picker<T> extends StatelessWidget {
  const _Picker({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final T? value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final v = items.containsKey(value) ? value : null;
    return InputDecorator(
      decoration: InputDecoration(labelText: label, errorText: errorText, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4)),
      isEmpty: v == null,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: v,
          isExpanded: true,
          items: [
            for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.categories, required this.value, required this.onChanged, this.errorText});
  final List<Category> categories;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    // Parents first, children indented beneath them.
    final parents = categories.where((c) => c.parentId == null).toList();
    final ordered = <Category>[];
    for (final p in parents) {
      ordered.add(p);
      ordered.addAll(categories.where((c) => c.parentId == p.id));
    }
    ordered.addAll(categories.where((c) => c.parentId != null && !parents.any((p) => p.id == c.parentId)));
    final v = ordered.any((c) => c.id == value) ? value : null;

    final names = {for (final c in categories) c.id: c.name};
    return InputDecorator(
      decoration: InputDecoration(labelText: 'Kategori', errorText: errorText, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4)),
      isEmpty: v == null,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: v,
          isExpanded: true,
          items: [
            for (final c in ordered)
              DropdownMenuItem(
                value: c.id,
                // Same alignment for every row; a subcategory names its
                // parent instead of being indented.
                child: CategoryLabel(category: c, parentName: names[c.parentId], avatarSize: 24),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _NoAccounts extends StatelessWidget {
  const _NoAccounts();

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Buat akun/dompet terlebih dahulu di tab Akun.', textAlign: TextAlign.center),
        ),
      );
}
