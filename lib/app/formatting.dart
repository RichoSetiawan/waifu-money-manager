import 'package:material_ui/material_ui.dart';

import '../core/errors/failures.dart';
import '../core/money/currency.dart';
import '../core/money/money_format.dart';
import '../core/time/time_zones.dart';
import '../features/ledger/domain/ledger_transaction.dart';
import 'theme.dart';

String formatMoney(int minor, [String currencyCode = 'IDR']) =>
    MoneyFormat.format(minor, Currencies.tryOf(currencyCode) ?? Currencies.idr);

/// [formatMoney], or `Rp ••••••` while balances are hidden (eye toggle).
String formatMoneyMasked(bool hidden, int minor, [String currencyCode = 'IDR']) => hidden
    ? '${(Currencies.tryOf(currencyCode) ?? Currencies.idr).symbol} ••••••'
    : formatMoney(minor, currencyCode);

const _monthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const monthsLong = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

String _pad2(int v) => v.toString().padLeft(2, '0');

/// `Sab, 29 Nov 2026`
String formatDate(DateTime instantUtc, String zoneId) {
  final w = TimeZones.toWallClock(instantUtc, zoneId);
  return '${_weekdays[w.weekday - 1]}, ${w.day} ${_monthsShort[w.month - 1]} ${w.year}';
}

/// `14:05`
String formatTime(DateTime instantUtc, String zoneId) {
  final w = TimeZones.toWallClock(instantUtc, zoneId);
  return '${_pad2(w.hour)}:${_pad2(w.minute)}';
}

String formatDayKey(DateTime instantUtc, String zoneId) {
  final w = TimeZones.toWallClock(instantUtc, zoneId);
  return '${w.year}-${_pad2(w.month)}-${_pad2(w.day)}';
}

String formatPercent(double? ratio) => ratio == null ? '—' : '${(ratio * 100).toStringAsFixed(1)}%';

Color typeColor(BuildContext c, TransactionType t) => switch (t) {
      TransactionType.income => AegisTheme.income(c),
      TransactionType.expense => AegisTheme.expense(c),
      TransactionType.transfer => AegisTheme.transfer(c),
    };

IconData typeIcon(TransactionType t) => switch (t) {
      TransactionType.income => Icons.south_west,
      TransactionType.expense => Icons.north_east,
      TransactionType.transfer => Icons.swap_horiz,
    };

/// Signed amount text from the perspective of the whole ledger.
String signedAmount(LedgerEntry e) => switch (e.type) {
      TransactionType.income => '+${formatMoney(e.amountMinor, e.currencyCode)}',
      TransactionType.expense => '-${formatMoney(e.amountMinor, e.currencyCode)}',
      TransactionType.transfer => formatMoney(e.amountMinor, e.currencyCode),
    };

void showError(BuildContext context, Object error) {
  // Only AppFailure messages are user-facing; anything else may contain
  // internals, so it is replaced by a generic message.
  final msg = error is AppFailure ? error.message : 'Terjadi kesalahan. Data tidak diubah.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}

void showInfo(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}
