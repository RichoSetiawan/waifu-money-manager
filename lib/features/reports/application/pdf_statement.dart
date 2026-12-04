import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/money/currency.dart';
import '../../../core/money/money_format.dart';
import '../../../core/time/report_period.dart';
import '../../../core/time/time_zones.dart';
import '../../ledger/domain/ledger_math.dart';
import '../../ledger/domain/ledger_transaction.dart';

class StatementCategoryLine {
  const StatementCategoryLine(this.name, this.totalMinor);
  final String name;
  final int totalMinor;
}

/// Printable statement for one period (Milestone 2 "PDF export").
///
/// Uses the PDF base-14 fonts so no font file has to be bundled; those
/// only cover Latin-1, so text is sanitised (emoji/CJK → `?`).
abstract final class PdfStatement {
  static const _months = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  static Future<Uint8List> build({
    required ReportPeriod period,
    required String periodLabel,
    required CashFlow cashFlow,
    required List<StatementCategoryLine> expenseByCategory,
    required List<StatementCategoryLine> incomeByCategory,
    required List<LedgerEntry> entries,
    required Map<String, String> accountNames,
    required Map<String, String> categoryNames,
    required Map<String, int> closingBalances,
    String currencyCode = 'IDR',
    DateTime? generatedAtUtc,
  }) {
    final cur = Currencies.tryOf(currencyCode) ?? Currencies.idr;
    String money(int v) => latin(MoneyFormat.format(v, cur));
    final generated = TimeZones.toWallClock(generatedAtUtc ?? DateTime.now().toUtc(), period.zoneId);
    final posted = entries.where((e) => e.status == TransactionStatus.posted).toList();

    final doc = pw.Document(title: latin('AegisLedger - $periodLabel'), author: 'AegisLedger');
    final small = const pw.TextStyle(fontSize: 8);
    final headerStyle = pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold);

    pw.Widget kv(String k, String v, {PdfColor? color}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(children: [
            pw.Expanded(child: pw.Text(latin(k))),
            pw.Text(v, style: pw.TextStyle(color: color, fontWeight: pw.FontWeight.bold)),
          ]),
        );

    pw.Widget catTable(String title, List<StatementCategoryLine> lines) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(latin(title), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            if (lines.isEmpty) pw.Text('Tidak ada data.', style: small),
            for (final l in lines) kv(l.name, money(l.totalMinor)),
          ],
        );

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      header: (ctx) => pw.Row(children: [
        pw.Text('AegisLedger', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.indigo)),
        pw.Spacer(),
        pw.Text(latin('Laporan $periodLabel'), style: small),
      ]),
      footer: (ctx) => pw.Row(children: [
        pw.Text(
          'Dibuat ${generated.day} ${_months[generated.month - 1]} ${generated.year} '
          '${_pad2(generated.hour)}:${_pad2(generated.minute)} (${period.zoneId}) - offline, tanpa server',
          style: small,
        ),
        pw.Spacer(),
        pw.Text('Hal. ${ctx.pageNumber}/${ctx.pagesCount}', style: small),
      ]),
      build: (ctx) => [
        pw.Header(level: 0, text: latin('Laporan Keuangan - $periodLabel')),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(
            child: pw.Column(children: [
              kv('Pemasukan', money(cashFlow.incomeMinor), color: PdfColors.green800),
              kv('Pengeluaran', money(cashFlow.expenseMinor), color: PdfColors.red800),
              kv('Arus kas bersih', money(cashFlow.netMinor)),
              kv('Rasio tabungan',
                  cashFlow.savingRate == null ? '-' : '${(cashFlow.savingRate! * 100).toStringAsFixed(1)}%'),
            ]),
          ),
          pw.SizedBox(width: 24),
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('Saldo akun saat ini', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              for (final e in closingBalances.entries) kv(e.key, money(e.value)),
            ]),
          ),
        ]),
        pw.SizedBox(height: 16),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(child: catTable('Pengeluaran per kategori', expenseByCategory)),
          pw.SizedBox(width: 24),
          pw.Expanded(child: catTable('Pemasukan per kategori', incomeByCategory)),
        ]),
        pw.SizedBox(height: 16),
        pw.Text('Transfer antar-akun tidak dihitung sebagai pemasukan/pengeluaran.', style: small),
        pw.SizedBox(height: 12),
        pw.Text('Rincian transaksi (${posted.length})', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.TableHelper.fromTextArray(
          headerStyle: headerStyle,
          cellStyle: small,
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
          columnWidths: {
            0: const pw.FixedColumnWidth(58),
            1: const pw.FixedColumnWidth(52),
            5: const pw.FixedColumnWidth(70),
          },
          cellAlignments: {5: pw.Alignment.centerRight},
          headers: ['Tanggal', 'Tipe', 'Akun', 'Kategori', 'Keterangan', 'Nominal'],
          data: [
            for (final e in posted)
              [
                _date(e),
                switch (e.type) {
                  TransactionType.income => 'Masuk',
                  TransactionType.expense => 'Keluar',
                  TransactionType.transfer => 'Transfer',
                },
                latin(e.type == TransactionType.transfer
                    ? '${accountNames[e.accountId] ?? '?'} -> ${accountNames[e.counterAccountId] ?? '?'}'
                    : accountNames[e.accountId] ?? '?'),
                latin(e.splits.map((s) => categoryNames[s.categoryId] ?? '?').join(', ')),
                latin([if (e.merchant != null) e.merchant!, if (e.note != null) e.note!].join(' - ')),
                '${e.type == TransactionType.expense ? '-' : e.type == TransactionType.income ? '+' : ''}${money(e.amountMinor)}',
              ],
          ],
        ),
      ],
    ));
    return doc.save();
  }

  static String _date(LedgerEntry e) {
    final w = TimeZones.toWallClock(e.occurredAtUtc, e.timezoneId);
    return '${_pad2(w.day)}/${_pad2(w.month)}/${w.year}';
  }

  static String _pad2(int v) => v.toString().padLeft(2, '0');

  /// Keeps printable Latin-1; maps common typography to ASCII.
  static String latin(String s) {
    final mapped = s
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('→', '->')
        .replaceAll('·', '-')
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('…', '...');
    final out = StringBuffer();
    for (final r in mapped.runes) {
      out.write((r >= 0x20 && r <= 0x7E) || (r >= 0xA0 && r <= 0xFF) ? String.fromCharCode(r) : '?');
    }
    return out.toString();
  }
}
