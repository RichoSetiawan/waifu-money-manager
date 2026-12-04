/// Currency metadata. Amounts are always stored as integer minor units
/// (TDD §5.1), so every currency needs a known exponent.
///
/// Decision (ADR-010): IDR uses exponent 0. ISO 4217 lists 2, but sen are
/// not in circulation and Indonesian receipts/banking apps show whole
/// rupiah. Storing exponent 0 keeps `amount_minor` == the rupiah value the
/// user sees.
class Currency {
  const Currency({
    required this.code,
    required this.exponent,
    required this.symbol,
    required this.name,
  });

  final String code;
  final int exponent;
  final String symbol;
  final String name;

  /// 10^exponent.
  int get minorPerMajor {
    var f = 1;
    for (var i = 0; i < exponent; i++) {
      f *= 10;
    }
    return f;
  }

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => code;
}

abstract final class Currencies {
  static const idr = Currency(code: 'IDR', exponent: 0, symbol: 'Rp', name: 'Rupiah');
  static const usd = Currency(code: 'USD', exponent: 2, symbol: r'$', name: 'US Dollar');
  static const eur = Currency(code: 'EUR', exponent: 2, symbol: '€', name: 'Euro');
  static const jpy = Currency(code: 'JPY', exponent: 0, symbol: '¥', name: 'Japanese Yen');
  static const sgd = Currency(code: 'SGD', exponent: 2, symbol: r'S$', name: 'Singapore Dollar');

  static const defaultCurrency = idr;

  static const all = <Currency>[idr, usd, eur, jpy, sgd];

  static final Map<String, Currency> _byCode = {for (final c in all) c.code: c};

  static Currency? tryOf(String code) => _byCode[code.toUpperCase()];

  static Currency of(String code) {
    final c = tryOf(code);
    if (c == null) throw ArgumentError.value(code, 'code', 'Unsupported currency');
    return c;
  }
}
