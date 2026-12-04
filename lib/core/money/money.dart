import 'currency.dart';

/// Immutable money value in integer minor units. Never use `double` for
/// stored amounts (TDD §5.1).
class Money implements Comparable<Money> {
  const Money(this.minor, this.currencyCode);

  factory Money.zero(String currencyCode) => Money(0, currencyCode);

  final int minor;
  final String currencyCode;

  Currency get currency => Currencies.of(currencyCode);

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;
  bool get isPositive => minor > 0;

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minor + other.minor, currencyCode);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minor - other.minor, currencyCode);
  }

  Money operator -() => Money(-minor, currencyCode);

  Money abs() => minor < 0 ? -this : this;

  void _assertSameCurrency(Money other) {
    if (other.currencyCode != currencyCode) {
      throw CurrencyMismatchException(currencyCode, other.currencyCode);
    }
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minor.compareTo(other.minor);
  }

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currencyCode == currencyCode;

  @override
  int get hashCode => Object.hash(minor, currencyCode);

  @override
  String toString() => '$minor $currencyCode(minor)';
}

class CurrencyMismatchException implements Exception {
  CurrencyMismatchException(this.left, this.right);
  final String left;
  final String right;

  @override
  String toString() => 'CurrencyMismatchException: $left vs $right';
}
