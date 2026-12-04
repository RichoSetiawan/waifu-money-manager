import 'package:aegis_ledger/core/money/currency.dart';
import 'package:aegis_ledger/core/money/money.dart';
import 'package:aegis_ledger/core/money/money_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Currency exponent', () {
    test('IDR stores whole rupiah (ADR-010)', () {
      expect(Currencies.idr.exponent, 0);
      expect(Currencies.idr.minorPerMajor, 1);
    });
    test('USD has cents', () => expect(Currencies.usd.minorPerMajor, 100));
  });

  group('Money arithmetic', () {
    test('adds and subtracts same currency', () {
      expect(const Money(15000, 'IDR') + const Money(2500, 'IDR'), const Money(17500, 'IDR'));
      expect(const Money(15000, 'IDR') - const Money(20000, 'IDR'), const Money(-5000, 'IDR'));
    });
    test('refuses mixed currencies', () {
      expect(() => const Money(1, 'IDR') + const Money(1, 'USD'), throwsA(isA<CurrencyMismatchException>()));
    });
    test('handles large IDR values without precision loss', () {
      const big = Money(9007199254740993, 'IDR'); // > 2^53, would break with double
      expect((big + const Money(1, 'IDR')).minor, 9007199254740994);
    });
  });

  group('MoneyFormat.format', () {
    test('IDR grouping', () {
      expect(MoneyFormat.format(0, Currencies.idr), 'Rp0');
      expect(MoneyFormat.format(999, Currencies.idr), 'Rp999');
      expect(MoneyFormat.format(15000, Currencies.idr), 'Rp15.000');
      expect(MoneyFormat.format(1234567, Currencies.idr), 'Rp1.234.567');
      expect(MoneyFormat.format(-2500, Currencies.idr), '-Rp2.500');
    });
    test('USD fraction', () {
      expect(MoneyFormat.format(1250, Currencies.usd), r'$12,50');
      expect(MoneyFormat.format(5, Currencies.usd), r'$0,05');
      expect(MoneyFormat.format(123456789, Currencies.usd, withSymbol: false), '1.234.567,89');
    });
  });

  group('MoneyFormat.tryParse', () {
    int? idr(String s) => MoneyFormat.tryParse(s, Currencies.idr);
    int? usd(String s) => MoneyFormat.tryParse(s, Currencies.usd);

    test('plain and grouped IDR', () {
      expect(idr('15000'), 15000);
      expect(idr('15.000'), 15000);
      expect(idr('Rp 15.000'), 15000);
      expect(idr('Rp15.000'), 15000);
      expect(idr('1.234.567'), 1234567);
      expect(idr('IDR 50.000'), 50000);
      expect(idr(' 7 500 '), 7500);
    });
    test('IDR rejects fractions it cannot store', () {
      expect(idr('15.000,50'), isNull);
      expect(idr('15,5'), isNull);
    });
    test('rejects malformed input', () {
      expect(idr(''), isNull);
      expect(idr('abc'), isNull);
      expect(idr('-5000'), isNull);
      expect(idr('1.23.456'), isNull);
      expect(idr('12.34.567'), isNull);
      expect(idr('.'), isNull);
    });
    test('USD decimals', () {
      expect(usd('12,50'), 1250);
      expect(usd('12.5'), 1250);
      expect(usd('1.234,56'), 123456);
      expect(usd('1,234.56'), 123456);
      expect(usd('0,05'), 5);
      expect(usd('1,999'), 199900); // 3 digits after a lone separator = grouping
      expect(usd('1,234'), 123400);
      expect(usd('1.2345'), isNull);
    });
    test('round-trips with format', () {
      for (final v in [0, 1, 999, 1000, 15000, 1234567, 999999999]) {
        expect(idr(MoneyFormat.format(v, Currencies.idr)), v);
      }
      for (final v in [0, 5, 1250, 123456, 99999999]) {
        expect(usd(MoneyFormat.format(v, Currencies.usd)), v);
      }
    });
  });
}
