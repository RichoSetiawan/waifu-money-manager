import 'dart:isolate';

import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/time/report_period.dart';
import '../../../core/time/time_zones.dart';
import '../../ledger/data/ledger_queries.dart';
import '../../ledger/domain/ledger_transaction.dart';
import '../application/csv_export.dart';
import '../application/pdf_statement.dart';
import 'report_widgets.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  PeriodKind _kind = PeriodKind.month;
  ReportPeriod? _period;
  bool _exporting = false;

  ReportPeriod _current(String tz) {
    final p = _period;
    if (p != null && p.zoneId == tz && p.kind == _kind) return p;
    final now = DateTime.now().toUtc();
    return switch (_kind) {
      PeriodKind.day => ReportPeriod.day(now, tz),
      PeriodKind.week => ReportPeriod.week(now, tz),
      PeriodKind.year => ReportPeriod.year(TimeZones.toWallClock(now, tz).year, tz),
      _ => ReportPeriod.monthOf(now, tz),
    };
  }

  String _label(ReportPeriod p) {
    final s = TimeZones.toWallClock(p.startUtc, p.zoneId);
    final e = TimeZones.toWallClock(p.endUtc.subtract(const Duration(milliseconds: 1)), p.zoneId);
    return switch (p.kind) {
      PeriodKind.day => formatDate(p.startUtc, p.zoneId),
      PeriodKind.week => '${s.day} ${monthsLong[s.month - 1]} – ${e.day} ${monthsLong[e.month - 1]} ${e.year}',
      PeriodKind.month => '${monthsLong[s.month - 1]} ${s.year}',
      PeriodKind.year => '${s.year}',
      PeriodKind.custom =>
        '${formatDate(p.startUtc, p.zoneId)} – ${formatDate(p.endUtc.subtract(const Duration(milliseconds: 1)), p.zoneId)}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final tz = ref.watch(timezoneProvider).asData?.value ?? TimeZones.defaultZone;
    final period = _current(tz);
    final t = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        SegmentedButton<PeriodKind>(
          segments: const [
            ButtonSegment(value: PeriodKind.day, label: Text('Hari')),
            ButtonSegment(value: PeriodKind.week, label: Text('Minggu')),
            ButtonSegment(value: PeriodKind.month, label: Text('Bulan')),
            ButtonSegment(value: PeriodKind.year, label: Text('Tahun')),
          ],
          selected: {_kind},
          onSelectionChanged: (s) => setState(() {
            _kind = s.first;
            _period = null;
          }),
        ),
        const SizedBox(height: 8),
        Row(children: [
          IconButton(
            tooltip: 'Sebelumnya',
            onPressed: () => setState(() => _period = period.previous()),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(child: Text(_label(period), textAlign: TextAlign.center, style: t.titleMedium)),
          IconButton(
            tooltip: 'Berikutnya',
            onPressed: () => setState(() => _period = period.next()),
            icon: const Icon(Icons.chevron_right),
          ),
        ]),
        const SizedBox(height: 8),
        CashFlowCard(period: period),
        const SizedBox(height: 16),
        _Section(title: 'Pengeluaran per kategori', child: CategoryBreakdown(period: period, type: TransactionType.expense)),
        const SizedBox(height: 16),
        _Section(title: 'Pemasukan per kategori', child: CategoryBreakdown(period: period, type: TransactionType.income)),
        const SizedBox(height: 16),
        Text('Transfer antar-akun tidak dihitung sebagai pemasukan atau pengeluaran.',
            style: t.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, children: [
          FilledButton.tonalIcon(
            onPressed: _exporting ? null : () => _exportCsv(period),
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('Ekspor CSV'),
          ),
          FilledButton.tonalIcon(
            onPressed: _exporting ? null : () => _exportPdf(period),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Ekspor PDF'),
          ),
        ]),
      ],
    );
  }

  Future<void> _exportCsv(ReportPeriod period) async {
    setState(() => _exporting = true);
    try {
      final q = ref.read(ledgerQueriesProvider);
      final entries = await q.all(TransactionFilter(period: period));
      final accountNames = ref.read(accountNamesProvider).asData?.value ?? const {};
      final categoryNames = {for (final c in ref.read(categoryByIdProvider).values) c.id: c.name};
      final csv = CsvExport.build(entries, accountNames: accountNames, categoryNames: categoryNames);
      final s = TimeZones.toWallClock(period.startUtc, period.zoneId);
      final name = 'aegisledger_${s.year}${s.month.toString().padLeft(2, '0')}${s.day.toString().padLeft(2, '0')}_${period.kind.name}.csv';
      final uri = await FilePicker.saveFile(
        fileName: name,
        bytes: Uint8List.fromList(utf8.encode(csv)),
        mimeType: 'text/csv',
        dialogTitle: 'Simpan laporan CSV',
      );
      if (mounted && uri != null) showInfo(context, '${entries.length} transaksi diekspor.');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportPdf(ReportPeriod period) async {
    setState(() => _exporting = true);
    try {
      final q = ref.read(ledgerQueriesProvider);
      final entries = await q.all(TransactionFilter(period: period));
      final cats = ref.read(categoryByIdProvider);
      final accountNames = ref.read(accountNamesProvider).asData?.value ?? const {};
      final cashFlow = await q.watchCashFlow(period).first;
      Future<List<StatementCategoryLine>> lines(TransactionType t) async => [
            for (final c in await q.watchCategoryTotals(period, t).first)
              StatementCategoryLine(cats[c.categoryId]?.name ?? '?', c.totalMinor),
          ];
      final balances = await q.watchAccountBalances().first;
      // Layout of long statements is CPU-heavy: build off the UI isolate.
      // Only plain data crosses the isolate boundary (no `this`, no ref).
      final label = _label(period);
      final expenseLines = await lines(TransactionType.expense);
      final incomeLines = await lines(TransactionType.income);
      final categoryNames = {for (final c in cats.values) c.id: c.name};
      final closing = {
        for (final b in balances.where((b) => b.account.currencyCode == 'IDR')) b.account.name: b.balanceMinor,
      };
      final names = Map<String, String>.of(accountNames);
      final bytes = await Isolate.run(() => PdfStatement.build(
            period: period,
            periodLabel: label,
            cashFlow: cashFlow,
            expenseByCategory: expenseLines,
            incomeByCategory: incomeLines,
            entries: entries,
            accountNames: names,
            categoryNames: categoryNames,
            closingBalances: closing,
          ));
      final s = TimeZones.toWallClock(period.startUtc, period.zoneId);
      final uri = await FilePicker.saveFile(
        fileName: 'aegisledger_${s.year}${s.month.toString().padLeft(2, '0')}${s.day.toString().padLeft(2, '0')}_${period.kind.name}.pdf',
        bytes: bytes,
        mimeType: 'application/pdf',
        dialogTitle: 'Simpan laporan PDF',
      );
      if (mounted && uri != null) showInfo(context, 'Laporan PDF tersimpan.');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            child,
          ]),
        ),
      );
}
