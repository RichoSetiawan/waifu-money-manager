import '../../../core/money/currency.dart';
import '../../../core/time/time_zones.dart';
import '../../ledger/domain/ledger_transaction.dart';

/// Builds an RFC 4180 CSV of ledger entries (TDD Milestone 1).
///
/// Amounts are exported in major units with `.` as decimal separator so
/// spreadsheets parse them as numbers regardless of locale-specific
/// thousands grouping. Cells that start with `= + - @` are prefixed with
/// `'` to prevent CSV formula injection when opened in Excel/Sheets.
abstract final class CsvExport {
  static const header = [
    'date_local',
    'time_local',
    'timezone',
    'type',
    'status',
    'amount',
    'currency',
    'account',
    'counter_account',
    'categories',
    'merchant',
    'note',
    'tags',
    'transaction_id',
  ];

  static String build(
    Iterable<LedgerEntry> entries, {
    required Map<String, String> accountNames,
    required Map<String, String> categoryNames,
  }) {
    final out = StringBuffer()
      ..write('﻿') // BOM so Excel opens UTF-8 correctly
      ..write(_row(header));
    for (final e in entries) {
      final local = TimeZones.toWallClock(e.occurredAtUtc, e.timezoneId);
      final currency = Currencies.tryOf(e.currencyCode) ?? Currencies.idr;
      out.write(_row([
        '${local.year.toString().padLeft(4, '0')}-${_pad2(local.month)}-${_pad2(local.day)}',
        '${_pad2(local.hour)}:${_pad2(local.minute)}',
        e.timezoneId,
        e.type.name,
        e.status.name,
        majorString(e.amountMinor, currency),
        e.currencyCode,
        accountNames[e.accountId] ?? e.accountId,
        e.counterAccountId == null ? '' : (accountNames[e.counterAccountId] ?? e.counterAccountId!),
        e.splits
            .map((s) => '${categoryNames[s.categoryId] ?? s.categoryId}=${majorString(s.amountMinor, currency)}')
            .join('; '),
        e.merchant ?? '',
        e.note ?? '',
        e.tags.join(' '),
        e.id,
      ]));
    }
    return out.toString();
  }

  static String majorString(int minor, Currency c) {
    if (c.exponent == 0) return minor.toString();
    final neg = minor < 0;
    final abs = minor.abs();
    final major = abs ~/ c.minorPerMajor;
    final frac = (abs % c.minorPerMajor).toString().padLeft(c.exponent, '0');
    return '${neg ? '-' : ''}$major.$frac';
  }

  static String _pad2(int v) => v.toString().padLeft(2, '0');

  static String _row(List<String> cells) => '${cells.map(escape).join(',')}\r\n';

  static String escape(String raw) {
    var v = raw;
    // OWASP: prefix every such cell. Amount cells are always positive, so
    // they are never affected.
    if (v.isNotEmpty && '=+-@\t\r'.contains(v[0])) {
      v = "'$v";
    }
    final needsQuotes = v.contains(',') || v.contains('"') || v.contains('\n') || v.contains('\r');
    if (needsQuotes) v = '"${v.replaceAll('"', '""')}"';
    return v;
  }
}
