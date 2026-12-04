import 'package:flutter/services.dart';

/// Formats money while typing, Indonesian style: `287888` → `287.888`,
/// and for currencies with decimals `1234,5` → `1.234,5`.
///
/// - Only digits (and one `,` when [decimals] > 0) are accepted.
/// - The caret stays after the same digit it was after.
/// - Backspace on a `.` deletes the digit before it (otherwise the
///   separator would just reappear and the key would seem dead).
///
/// The text stays parseable by `MoneyFormat.tryParse`.
class MoneyInputFormatter extends TextInputFormatter {
  MoneyInputFormatter({this.decimals = 0, this.maxIntegerDigits = 15});

  /// Currency exponent (IDR 0, USD 2).
  final int decimals;
  final int maxIntegerDigits;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    var caret = newValue.selection.isValid ? newValue.selection.extentOffset : text.length;

    // Backspace right after a grouping dot: remove the digit before it.
    final old = oldValue.text;
    if (text.length == old.length - 1 &&
        caret >= 0 &&
        caret < old.length &&
        old[caret] == '.' &&
        text == old.substring(0, caret) + old.substring(caret + 1) &&
        caret > 0) {
      text = text.substring(0, caret - 1) + text.substring(caret);
      caret -= 1;
    }

    // Significant characters before the caret (digits and the decimal comma).
    bool significant(String ch) => _isDigit(ch) || (decimals > 0 && ch == ',');
    var before = 0;
    for (var i = 0; i < caret && i < text.length; i++) {
      if (significant(text[i])) before++;
    }

    final formatted = format(text, decimals: decimals, maxIntegerDigits: maxIntegerDigits);

    // Put the caret after the same number of significant characters.
    var pos = 0, seen = 0;
    while (pos < formatted.length && seen < before) {
      if (significant(formatted[pos])) seen++;
      pos++;
    }
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: pos));
  }

  /// Formats any typed/pasted text (non-digits are dropped).
  static String format(String input, {int decimals = 0, int maxIntegerDigits = 15}) {
    var intPart = input;
    String? frac;
    if (decimals > 0) {
      final comma = input.indexOf(',');
      if (comma >= 0) {
        intPart = input.substring(0, comma);
        frac = input.substring(comma + 1).replaceAll(RegExp(r'\D'), '');
        if (frac.length > decimals) frac = frac.substring(0, decimals);
      }
    }
    var digits = intPart.replaceAll(RegExp(r'\D'), '');
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.length > maxIntegerDigits) digits = digits.substring(0, maxIntegerDigits);
    if (digits.isEmpty && frac != null) digits = '0';
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
      grouped.write(digits[i]);
    }
    return frac == null ? grouped.toString() : '$grouped,$frac';
  }

  static bool _isDigit(String ch) => ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
}
