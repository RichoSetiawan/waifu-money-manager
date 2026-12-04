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
import '../data/goal_repository.dart';
import '../domain/goal.dart';

const goalIcons = <String, IconData>{
  'savings': Icons.savings,
  'home': Icons.home,
  'flight': Icons.flight,
  'school': Icons.school,
  'laptop': Icons.laptop_mac,
  'car': Icons.directions_car,
  'health': Icons.health_and_safety,
  'gift': Icons.card_giftcard,
  'game': Icons.sports_esports,
  'shield': Icons.shield,
};

IconData goalIcon(String key) => goalIcons[key] ?? Icons.savings;

class GoalsTab extends ConsumerWidget {
  const GoalsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalProgressProvider);
    final pending = ref.watch(pendingProposalsProvider).asData?.value ?? const <PendingProposal>[];
    return goals.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => const Center(child: Text('Gagal memuat target.')),
      data: (list) {
        final active = list.where((g) => g.goal.isActive).toList();
        final archived = list.where((g) => !g.goal.isActive).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          children: [
            const _AllocationHint(),
            if (pending.isNotEmpty) _PendingCard(pending: pending),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(children: [
                  Icon(Icons.savings_outlined, size: 48, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 8),
                  Text('Belum ada target', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text(
                    'Target memakai alokasi virtual: uang tetap di dompetmu, aplikasi hanya mencatat '
                    'berapa yang kamu sisihkan. Saldo akun tidak berubah.',
                    textAlign: TextAlign.center,
                  ),
                ]),
              ),
            for (final g in active) GoalCard(progress: g),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: () => showGoalForm(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Target baru'),
              ),
            ),
            if (archived.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Diarsipkan', style: Theme.of(context).textTheme.labelLarge),
              for (final g in archived) GoalCard(progress: g),
            ],
          ],
        );
      },
    );
  }
}

/// Warns when virtual allocations exceed real balances (TDD §11.1: goals
/// must never silently change wallet balances — so we say it explicitly).
class _AllocationHint extends ConsumerWidget {
  const _AllocationHint();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allocated = ref.watch(allocatedByCurrencyProvider).asData?.value ?? const <String, int>{};
    final balances = ref.watch(accountBalancesProvider).asData?.value ?? const <AccountBalance>[];
    final over = <String>[];
    for (final e in allocated.entries) {
      final total = balances.where((b) => b.account.currencyCode == e.key).fold(0, (s, b) => s + b.balanceMinor);
      if (e.value > total) over.add(e.key);
    }
    if (over.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(Icons.info_outline, color: scheme.onErrorContainer),
        title: Text('Alokasi melebihi saldo', style: TextStyle(color: scheme.onErrorContainer)),
        subtitle: Text(
          'Total dana yang dialokasikan ke target lebih besar dari total saldo akunmu. '
          'Pertimbangkan melepas sebagian alokasi.',
          style: TextStyle(color: scheme.onErrorContainer),
        ),
      ),
    );
  }
}

class _PendingCard extends ConsumerWidget {
  const _PendingCard({required this.pending});
  final List<PendingProposal> pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final svc = ref.read(goalServiceProvider);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Usulan alokasi otomatis', style: Theme.of(context).textTheme.titleSmall),
          const Text('Dari pemasukan terbaru, sesuai aturan yang kamu buat. Konfirmasi atau abaikan.',
              style: TextStyle(fontSize: 12)),
          for (final p in pending)
            Row(children: [
              Expanded(
                child: Text('${p.goalName}: ${formatMoney(p.contribution.amountMinor, p.currencyCode)}',
                    overflow: TextOverflow.ellipsis),
              ),
              IconButton(
                tooltip: 'Abaikan',
                icon: const Icon(Icons.close),
                onPressed: () => svc.dismissProposal(p.contribution.id),
              ),
              IconButton(
                tooltip: 'Konfirmasi',
                icon: const Icon(Icons.check_circle),
                onPressed: () async {
                  try {
                    await svc.confirmProposal(p.contribution.id);
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                },
              ),
            ]),
        ]),
      ),
    );
  }
}

class GoalCard extends ConsumerWidget {
  const GoalCard({super.key, required this.progress, this.compact = false});
  final GoalProgress progress;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = progress.goal;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    final perMonth = progress.perMonthNeeded(DateTime.now().toUtc());
    final done = g.completedAtUtc != null;

    final body = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: done ? Colors.amber.shade600 : scheme.primaryContainer,
            child: Icon(done ? Icons.emoji_events : goalIcon(g.iconKey),
                size: 20, color: done ? Colors.white : scheme.onPrimaryContainer),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(g.name, style: t.titleSmall, overflow: TextOverflow.ellipsis),
              Text(
                [
                  if (done) 'Tercapai ${formatDate(g.completedAtUtc!, tz)}',
                  if (!done && g.targetDateUtc != null) 'Tenggat ${formatDate(g.targetDateUtc!, tz)}',
                  if (g.autoRule != null) 'Otomatis ${g.autoRule!.percent}%',
                ].join(' · ').ifEmpty('Tanpa tenggat'),
                style: t.bodySmall,
              ),
            ]),
          ),
          Text('${(progress.ratio * 100).floor()}%', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress.ratio,
            minHeight: 8,
            color: done ? Colors.amber.shade700 : null,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${formatMoney(progress.allocatedMinor, g.currencyCode)} dari ${formatMoney(g.targetMinor, g.currencyCode)}'
          '${perMonth != null ? ' · perlu ${formatMoney(perMonth, g.currencyCode)}/bulan' : ''}',
          style: t.bodySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ]),
    );
    if (compact) return body;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: () => showGoalSheet(context, g.id), child: body),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

// ------------------------------------------------------------- detail sheet

Future<void> showGoalSheet(BuildContext context, String goalId) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _GoalSheet(goalId: goalId),
    );

class _GoalSheet extends ConsumerWidget {
  const _GoalSheet({required this.goalId});
  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(goalProgressProvider).asData?.value.where((g) => g.goal.id == goalId).firstOrNull;
    if (progress == null) return const SizedBox(height: 120);
    final g = progress.goal;
    final contributions = ref.watch(goalContributionsProvider(goalId)).asData?.value ?? const <GoalContribution>[];
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    final svc = ref.read(goalServiceProvider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          GoalCard(progress: progress, compact: true),
          if (g.isActive)
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(
                onPressed: () => _amount(context, ref, g, release: false),
                icon: const Icon(Icons.add),
                label: const Text('Sisihkan'),
              ),
              OutlinedButton.icon(
                onPressed: progress.allocatedMinor > 0 ? () => _amount(context, ref, g, release: true) : null,
                icon: const Icon(Icons.remove),
                label: const Text('Lepas'),
              ),
              OutlinedButton.icon(
                onPressed: () => showGoalForm(context, ref, editing: g),
                icon: const Icon(Icons.edit),
                label: const Text('Ubah'),
              ),
            ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            TextButton.icon(
              onPressed: () => svc.setArchived(g.id, g.isActive),
              icon: Icon(g.isActive ? Icons.archive_outlined : Icons.unarchive),
              label: Text(g.isActive ? 'Arsipkan' : 'Aktifkan lagi'),
            ),
            TextButton.icon(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Hapus target?'),
                    content: const Text('Alokasi virtual target ini ikut terhapus. Transaksi dan saldo tidak berubah.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
                    ],
                  ),
                );
                if (ok == true) {
                  await svc.delete(g.id);
                  if (context.mounted) Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus'),
            ),
          ]),
          const Divider(),
          Text('Riwayat alokasi', style: Theme.of(context).textTheme.titleSmall),
          if (contributions.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('Belum ada alokasi.')),
          for (final c in contributions)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                c.amountMinor > 0 ? Icons.south_west : Icons.north_east,
                color: c.status == ContributionStatus.confirmed ? null : Theme.of(context).disabledColor,
              ),
              title: Text(
                '${c.amountMinor > 0 ? '+' : '−'}${formatMoney(c.amountMinor.abs(), g.currencyCode)}',
                style: TextStyle(
                  decoration: c.status == ContributionStatus.confirmed || c.status == ContributionStatus.pending
                      ? null
                      : TextDecoration.lineThrough,
                ),
              ),
              subtitle: Text([
                formatDate(c.createdAtUtc, tz),
                if (c.note != null) c.note!,
                switch (c.status) {
                  ContributionStatus.pending => 'menunggu konfirmasi',
                  ContributionStatus.dismissed => 'diabaikan',
                  ContributionStatus.reversed => 'dibatalkan (pemasukan di-void)',
                  ContributionStatus.confirmed => '',
                },
              ].where((s) => s.isNotEmpty).join(' · ')),
            ),
        ],
      ),
    );
  }

  Future<void> _amount(BuildContext context, WidgetRef ref, Goal g, {required bool release}) async {
    final ctrl = TextEditingController();
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(release ? 'Lepas alokasi' : 'Sisihkan untuk ${g.name}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [MoneyInputFormatter()],
            decoration: const InputDecoration(labelText: 'Nominal', prefixText: 'Rp '),
          ),
          TextField(controller: note, decoration: const InputDecoration(labelText: 'Catatan (opsional)')),
          const SizedBox(height: 8),
          const Text('Alokasi virtual: tidak membuat transaksi dan tidak mengubah saldo akun.',
              style: TextStyle(fontSize: 12)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    final amount = MoneyFormat.tryParse(ctrl.text, Currencies.tryOf(g.currencyCode) ?? Currencies.idr);
    final noteText = note.text;
    ctrl.dispose();
    note.dispose();
    if (ok != true || !context.mounted) return;
    if (amount == null || amount <= 0) {
      showError(context, ValidationFailure(const [ValidationIssue('amount_invalid', 'Masukkan nominal yang valid.')]));
      return;
    }
    try {
      await ref.read(goalServiceProvider).contribute(g.id, release ? -amount : amount, note: noteText);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

// --------------------------------------------------------------------- form

Future<void> showGoalForm(BuildContext context, WidgetRef ref, {Goal? editing}) => Navigator.of(context).push(
      MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => _GoalForm(editing: editing)),
    );

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({this.editing});
  final Goal? editing;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  late final _name = TextEditingController(text: widget.editing?.name);
  late final _target = TextEditingController(
      text: widget.editing == null ? '' : MoneyFormat.format(widget.editing!.targetMinor, Currencies.idr, withSymbol: false));
  late final _percent = TextEditingController(text: '${widget.editing?.autoRule?.percent ?? 10}');
  late final _cap = TextEditingController(
      text: widget.editing?.autoRule?.capMinor == null
          ? ''
          : MoneyFormat.format(widget.editing!.autoRule!.capMinor!, Currencies.idr, withSymbol: false));
  late String _icon = widget.editing?.iconKey ?? 'savings';
  late DateTime? _date = widget.editing?.targetDateUtc;
  late bool _auto = widget.editing?.autoRule != null;
  late String? _accountId = widget.editing?.autoRule?.accountId;
  late bool _confirm = widget.editing?.autoRule?.requireConfirmation ?? true;
  late int _priority = widget.editing?.priority ?? 0;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _percent.dispose();
    _cap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    final accounts = ref.watch(activeAccountsProvider).asData?.value ?? const <Account>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.editing == null ? 'Target baru' : 'Ubah target'),
        actions: [TextButton(onPressed: _save, child: const Text('Simpan'))],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama target', hintText: 'Dana darurat, Laptop, Liburan…')),
        const SizedBox(height: 12),
        TextField(
          controller: _target,
          keyboardType: TextInputType.number,
          inputFormatters: [MoneyInputFormatter()],
          decoration: const InputDecoration(labelText: 'Nominal target', prefixText: 'Rp '),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(_date == null ? 'Tanpa tenggat' : 'Tenggat ${formatDate(_date!, tz)}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (_date != null) IconButton(onPressed: () => setState(() => _date = null), icon: const Icon(Icons.clear)),
            TextButton(
              onPressed: () async {
                final now = TimeZones.toWallClock(DateTime.now().toUtc(), tz);
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime(now.year, now.month, now.day + 1),
                  lastDate: DateTime(now.year + 30),
                  initialDate: DateTime(now.year, now.month + 6, now.day),
                );
                if (picked != null) {
                  setState(() => _date = TimeZones.fromWallClock(tz, picked.year, picked.month, picked.day, 23, 59));
                }
              },
              child: const Text('Pilih'),
            ),
          ]),
        ),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final e in goalIcons.entries)
            ChoiceChip(
              selected: _icon == e.key,
              onSelected: (_) => setState(() => _icon = e.key),
              label: Icon(e.value, size: 18),
            ),
        ]),
        const Divider(height: 32),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _auto,
          onChanged: (v) => setState(() => _auto = v),
          title: const Text('Alokasi otomatis dari pemasukan'),
          subtitle: const Text('Persentase dari setiap pemasukan, dengan batas maksimal. Tidak memindahkan uang.'),
        ),
        if (_auto) ...[
          Row(children: [
            Expanded(
              child: TextField(
                controller: _percent,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Persentase', suffixText: '%'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _cap,
                keyboardType: TextInputType.number,
                inputFormatters: [MoneyInputFormatter()],
                decoration: const InputDecoration(labelText: 'Maks. per pemasukan', prefixText: 'Rp ', hintText: 'opsional'),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _accountId,
            decoration: const InputDecoration(labelText: 'Sumber pemasukan'),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('Semua akun')),
              for (final a in accounts) DropdownMenuItem<String?>(value: a.id, child: Text(a.name)),
            ],
            onChanged: (v) => setState(() => _accountId = v),
          ),
          const SizedBox(height: 8),
          Row(children: [
            const Expanded(child: Text('Prioritas (kecil = lebih dulu)')),
            IconButton(onPressed: _priority > 0 ? () => setState(() => _priority--) : null, icon: const Icon(Icons.remove)),
            Text('$_priority'),
            IconButton(onPressed: () => setState(() => _priority++), icon: const Icon(Icons.add)),
          ]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _confirm,
            onChanged: (v) => setState(() => _confirm = v),
            title: const Text('Minta konfirmasi dulu'),
            subtitle: const Text('Usulan alokasi muncul di tab Target untuk dikonfirmasi.'),
          ),
        ],
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ]),
    );
  }

  Future<void> _save() async {
    final target = MoneyFormat.tryParse(_target.text, Currencies.idr);
    if (target == null) {
      setState(() => _error = 'Masukkan nominal target yang valid.');
      return;
    }
    AutoAllocationRule? rule;
    if (_auto) {
      final pct = int.tryParse(_percent.text.trim());
      final cap = _cap.text.trim().isEmpty ? null : MoneyFormat.tryParse(_cap.text, Currencies.idr);
      if (pct == null || (_cap.text.trim().isNotEmpty && cap == null)) {
        setState(() => _error = 'Periksa persentase dan batas alokasi.');
        return;
      }
      rule = AutoAllocationRule(percent: pct, accountId: _accountId, capMinor: cap, requireConfirmation: _confirm);
    }
    final svc = ref.read(goalServiceProvider);
    try {
      if (widget.editing == null) {
        await svc.create(
            name: _name.text, targetMinor: target, targetDateUtc: _date, iconKey: _icon, priority: _priority, autoRule: rule);
      } else {
        await svc.update(widget.editing!.id,
            name: _name.text, targetMinor: target, targetDateUtc: _date, iconKey: _icon, priority: _priority, autoRule: rule);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _error = e is AppFailure ? e.message : 'Gagal menyimpan target.');
    }
  }
}
