import 'currency.dart';

/// Indonesian-style formatting/parsing: `.` = thousands separator,
/// `,` = decimal separator. Implemented without `intl` to keep the domain
/// layer dependency-free and deterministic.
abstract final class MoneyFormat {
  /// Formats [minor] for display, e.g. `Rp15.000`, `-Rp2.500`, `$12,50`.
  static String format(int minor, Currency currency, {bool withSymbol = true}) {
    final negative = minor < 0;
    final abs = minor.abs();
    final factor = currency.minorPerMajor;
    final major = abs ~/ factor;
    final frac = abs % factor;

    final buf = StringBuffer();
    if (negative) buf.write('-');
    if (withSymbol) buf.write(currency.symbol);
    buf.write(_groupThousands(major));
    if (currency.exponent > 0) {
      buf
        ..write(',')
        ..write(frac.toString().padLeft(currency.exponent, '0'));
    }
    return buf.toString();
  }

  static String _groupThousands(int value) {
    final s = value.toString();
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) out.write('.');
      out.write(s[i]);
    }
    return out.toString();
  }

  /// Parses user/OCR input into minor units. Accepts forms like
  /// `15000`, `15.000`, `Rp 15.000`, `15.000,50`, `1.234.567,8`.
  ///
  /// Returns `null` when the input is not a valid non-negative amount or
  /// has more fraction digits than the currency allows.
  ///
  /// Ambiguity rule: a single `.` or `,` followed by exactly 3 digits is a
  /// thousands separator (`15.000` → 15000). For exponent-0 currencies any
  /// separator is treated as grouping, except a `,` followed by 1–2 digits
  /// which is rejected as a fraction that the currency cannot hold.
  static int? tryParse(String input, Currency currency) {
    var s = input.trim();
    if (s.isEmpty) return null;
    s = s.replaceAll(RegExp(r'\s'), '');
    s = s.replaceAll(currency.symbol, '');
    s = s.replaceAll(RegExp(currency.code, caseSensitive: false), '');
    if (s.startsWith('-')) return null;
    if (!RegExp(r'^[0-9.,]+$').hasMatch(s)) return null;
    if (!RegExp(r'[0-9]').hasMatch(s)) return null;

    String intPart;
    String fracPart = '';

    final lastComma = s.lastIndexOf(',');
    final lastDot = s.lastIndexOf('.');

    if (lastComma >= 0 && lastDot >= 0) {
      // Both present: whichever comes last is the decimal separator.
      final decimalIdx = lastComma > lastDot ? lastComma : lastDot;
      final groupSep = lastComma > lastDot ? '.' : ',';
      intPart = s.substring(0, decimalIdx);
      fracPart = s.substring(decimalIdx + 1);
      if (fracPart.contains('.') || fracPart.contains(',')) return null;
      if (!_validGrouping(intPart, groupSep)) return null;
      intPart = intPart.replaceAll(groupSep, '');
    } else if (lastComma >= 0 || lastDot >= 0) {
      final sep = lastComma >= 0 ? ',' : '.';
      final parts = s.split(sep);
      final tail = parts.last;
      final isGrouping = parts.length > 2 || tail.length == 3;
      if (isGrouping) {
        if (!_validGrouping(s, sep)) return null;
        intPart = s.replaceAll(sep, '');
      } else {
        intPart = parts.first;
        fracPart = tail;
      }
    } else {
      intPart = s;
    }

    if (intPart.isEmpty) intPart = '0';
    if (fracPart.length > currency.exponent) return null;

    final major = int.tryParse(intPart);
    if (major == null) return null;
    final fracPadded = fracPart.padRight(currency.exponent, '0');
    final frac = fracPadded.isEmpty ? 0 : int.parse(fracPadded);
    return major * currency.minorPerMajor + frac;
  }

  static bool _validGrouping(String s, String sep) {
    if (!s.contains(sep)) return true;
    final groups = s.split(sep);
    if (groups.first.isEmpty || groups.first.length > 3) return false;
    for (var i = 1; i < groups.length; i++) {
      if (groups[i].length != 3) return false;
    }
    return true;
  }
}
