import 'package:aegis_ledger/app/money_input.dart';
import 'package:aegis_ledger/core/money/currency.dart';
import 'package:aegis_ledger/core/money/money_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue v(String text, [int? caret]) =>
    TextEditingValue(text: text, selection: TextSelection.collapsed(offset: caret ?? text.length));

void main() {
  final idr = MoneyInputFormatter();
  final usd = MoneyInputFormatter(decimals: 2);

  test('groups thousands while typing and stays parseable', () {
    var value = v('');
    for (final ch in '287888'.split('')) {
      value = idr.formatEditUpdate(value, v(value.text + ch));
    }
    expect(value.text, '287.888');
    expect(value.selection.extentOffset, value.text.length);
    expect(MoneyFormat.tryParse(value.text, Currencies.idr), 287888);
    expect(MoneyInputFormatter.format('1234567'), '1.234.567');
    expect(MoneyInputFormatter.format('Rp 25.000'), '25.000', reason: 'paste with symbol');
    expect(MoneyInputFormatter.format('007'), '7');
    expect(MoneyInputFormatter.format(''), '');
  });

  test('caret stays after the same digit when editing in the middle', () {
    // "1.234" → insert "5" after "1" → "15.234"
    final r = idr.formatEditUpdate(v('1.234', 1), v('15.234', 2));
    expect(r.text, '15.234');
    expect(r.selection.extentOffset, 2);
  });

  test('backspace on a separator deletes the digit before it', () {
    // "12.345", caret after the dot (3); backspace removes "." → "12345"
    final r = idr.formatEditUpdate(v('12.345', 3), v('12345', 2));
    expect(r.text, '1.345');
    expect(r.selection.extentOffset, 1);
  });

  test('currencies with decimals keep a comma and at most two decimals', () {
    expect(usd.formatEditUpdate(v('1.234'), v('1.234,567')).text, '1.234,56');
    expect(usd.formatEditUpdate(v(''), v(',5')).text, '0,5');
    expect(MoneyFormat.tryParse('1.234,56', Currencies.tryOf('USD')!), 123456);
    // IDR has no decimals: a comma is simply ignored.
    expect(idr.formatEditUpdate(v('12'), v('12,')).text, '12');
  });
}
