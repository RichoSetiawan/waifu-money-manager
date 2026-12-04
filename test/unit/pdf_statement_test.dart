import 'package:aegis_ledger/core/time/report_period.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_math.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:aegis_ledger/features/reports/application/pdf_statement.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('latin() keeps Indonesian text and replaces what base-14 fonts cannot draw', () {
    expect(PdfStatement.latin('Warung Bu Sri — Rp15.000 → BCA'), 'Warung Bu Sri - Rp15.000 -> BCA');
    expect(PdfStatement.latin('Café ✨ ラーメン'), 'Café ? ????');
  });

  test('builds a valid PDF, including many rows and non-Latin text', () async {
    final entries = [
      for (var i = 0; i < 120; i++)
        LedgerEntry(
          id: 't$i',
          type: i.isEven ? TransactionType.expense : TransactionType.income,
          status: TransactionStatus.posted,
          amountMinor: 1000 + i,
          currencyCode: 'IDR',
          accountId: 'a',
          occurredAtUtc: DateTime.utc(2026, 11, 1 + i % 28),
          timezoneId: 'Asia/Jakarta',
          merchant: i == 3 ? 'ラーメン屋 🍜' : 'Toko $i',
          createdAtUtc: DateTime.utc(2026),
          splits: [LedgerSplit(id: 's$i', categoryId: 'c', amountMinor: 1000 + i)],
        ),
    ];
    final bytes = await PdfStatement.build(
      period: ReportPeriod.month(2026, 11, 'Asia/Jakarta'),
      periodLabel: 'November 2026',
      cashFlow: const CashFlow(incomeMinor: 5000000, expenseMinor: 1250000),
      expenseByCategory: const [StatementCategoryLine('Makan & Minum', 1250000)],
      incomeByCategory: const [StatementCategoryLine('Gaji', 5000000)],
      entries: entries,
      accountNames: const {'a': 'Dompet'},
      categoryNames: const {'c': 'Makan & Minum'},
      closingBalances: const {'Dompet': 3750000},
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(3000));
  });
}
