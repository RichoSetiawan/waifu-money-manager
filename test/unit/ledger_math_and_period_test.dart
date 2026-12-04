import 'package:aegis_ledger/core/time/report_period.dart';
import 'package:aegis_ledger/core/time/time_zones.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_math.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

LedgerEntry _e(TransactionType type, int amount, String account,
        {String? to, TransactionStatus status = TransactionStatus.posted}) =>
    LedgerEntry(
      id: '$type-$amount-$account-$to',
      type: type,
      status: status,
      amountMinor: amount,
      currencyCode: 'IDR',
      accountId: account,
      counterAccountId: to,
      occurredAtUtc: DateTime.utc(2026, 11, 1),
      timezoneId: 'Asia/Jakarta',
      createdAtUtc: DateTime.utc(2026, 11, 1),
    );

void main() {
  group('LedgerMath.balanceOf', () {
    final entries = [
      _e(TransactionType.income, 1000000, 'wallet'),
      _e(TransactionType.expense, 25000, 'wallet'),
      _e(TransactionType.transfer, 300000, 'wallet', to: 'bank'),
      _e(TransactionType.transfer, 50000, 'bank', to: 'wallet'),
      _e(TransactionType.expense, 999999, 'wallet', status: TransactionStatus.voided),
      _e(TransactionType.income, 777, 'wallet', status: TransactionStatus.draft),
    ];

    test('applies income, expense and both transfer directions', () {
      expect(LedgerMath.balanceOf('wallet', 100000, entries), 100000 + 1000000 - 25000 - 300000 + 50000);
      expect(LedgerMath.balanceOf('bank', 0, entries), 300000 - 50000);
    });

    test('voided and draft transactions are ignored', () {
      expect(LedgerMath.balanceOf('other', 5, entries), 5);
    });

    test('transfers conserve the total across accounts', () {
      final before = 100000 + 0;
      final after = LedgerMath.balanceOf('wallet', 100000, entries) + LedgerMath.balanceOf('bank', 0, entries);
      final cf = LedgerMath.cashFlow(entries);
      expect(after - before, cf.netMinor);
    });
  });

  group('CashFlow', () {
    test('excludes transfers', () {
      final cf = LedgerMath.cashFlow([
        _e(TransactionType.income, 1000, 'a'),
        _e(TransactionType.expense, 400, 'a'),
        _e(TransactionType.transfer, 5000, 'a', to: 'b'),
      ]);
      expect(cf.incomeMinor, 1000);
      expect(cf.expenseMinor, 400);
      expect(cf.netMinor, 600);
      expect(cf.savingRate, closeTo(0.6, 1e-9));
    });

    test('saving rate is undefined when income is zero', () {
      expect(const CashFlow(incomeMinor: 0, expenseMinor: 500).savingRate, isNull);
    });

    test('saving rate can be negative when overspending', () {
      expect(const CashFlow(incomeMinor: 1000, expenseMinor: 1500).savingRate, closeTo(-0.5, 1e-9));
    });
  });

  group('ReportPeriod (Asia/Jakarta, UTC+7)', () {
    const tz = 'Asia/Jakarta';

    test('month boundaries are local midnight', () {
      final p = ReportPeriod.month(2026, 11, tz);
      expect(p.startUtc, DateTime.utc(2026, 10, 31, 17));
      expect(p.endUtc, DateTime.utc(2026, 11, 30, 17));
    });

    test('a transaction at 00:30 WIB on Dec 1 belongs to December, not November', () {
      final instant = TimeZones.fromWallClock(tz, 2026, 12, 1, 0, 30); // = Nov 30 17:30 UTC
      expect(instant, DateTime.utc(2026, 11, 30, 17, 30));
      expect(ReportPeriod.month(2026, 11, tz).contains(instant), isFalse);
      expect(ReportPeriod.month(2026, 12, tz).contains(instant), isTrue);
    });

    test('month navigation crosses years', () {
      final dec = ReportPeriod.month(2026, 12, tz);
      expect(dec.next(), ReportPeriod.month(2027, 1, tz));
      expect(ReportPeriod.month(2026, 1, tz).previous(), ReportPeriod.month(2025, 12, tz));
    });

    test('week starts on Monday', () {
      // Sunday 29 Nov 2026, 10:00 WIB
      final p = ReportPeriod.week(TimeZones.fromWallClock(tz, 2026, 11, 29, 10), tz);
      final start = TimeZones.toWallClock(p.startUtc, tz);
      expect(start.weekday, DateTime.monday);
      expect((start.year, start.month, start.day), (2026, 11, 23));
      expect(p.endUtc.difference(p.startUtc), const Duration(days: 7));
      expect(p.next().startUtc, p.endUtc);
    });

    test('day and year periods', () {
      final d = ReportPeriod.day(TimeZones.fromWallClock(tz, 2026, 2, 28, 23, 59), tz);
      expect(d.endUtc.difference(d.startUtc), const Duration(days: 1));
      expect(d.next(), ReportPeriod.day(TimeZones.fromWallClock(tz, 2026, 3, 1), tz));
      final y = ReportPeriod.year(2028, tz); // leap year
      expect(y.endUtc.difference(y.startUtc), const Duration(days: 366));
    });

    test('other Indonesian zones', () {
      expect(ReportPeriod.month(2026, 1, 'Asia/Jayapura').startUtc, DateTime.utc(2025, 12, 31, 15));
      expect(ReportPeriod.month(2026, 1, 'Asia/Makassar').startUtc, DateTime.utc(2025, 12, 31, 16));
    });
  });
}
