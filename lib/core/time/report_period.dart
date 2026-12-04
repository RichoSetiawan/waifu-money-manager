import 'time_zones.dart';

enum PeriodKind { day, week, month, year, custom }

/// Half-open interval [startUtc, endUtc) of absolute instants. Periods are
/// computed from wall-clock boundaries in the user's zone (TDD §6.4).
class ReportPeriod {
  ReportPeriod._(this.kind, this.startUtc, this.endUtc, this.zoneId) {
    if (!endUtc.isAfter(startUtc)) {
      throw ArgumentError('Period end must be after start');
    }
  }

  final PeriodKind kind;
  final DateTime startUtc;
  final DateTime endUtc;
  final String zoneId;

  int get startMs => startUtc.millisecondsSinceEpoch;
  int get endMs => endUtc.millisecondsSinceEpoch;

  bool contains(DateTime instant) {
    final t = instant.toUtc();
    return !t.isBefore(startUtc) && t.isBefore(endUtc);
  }

  static ReportPeriod day(DateTime instant, String zoneId) {
    final w = TimeZones.toWallClock(instant, zoneId);
    final start = TimeZones.fromWallClock(zoneId, w.year, w.month, w.day);
    final end = TimeZones.fromWallClock(zoneId, w.year, w.month, w.day + 1);
    return ReportPeriod._(PeriodKind.day, start, end, zoneId);
  }

  /// ISO week, Monday start.
  static ReportPeriod week(DateTime instant, String zoneId) {
    final w = TimeZones.toWallClock(instant, zoneId);
    final mondayDay = w.day - (w.weekday - DateTime.monday);
    final start = TimeZones.fromWallClock(zoneId, w.year, w.month, mondayDay);
    final end = TimeZones.fromWallClock(zoneId, w.year, w.month, mondayDay + 7);
    return ReportPeriod._(PeriodKind.week, start, end, zoneId);
  }

  static ReportPeriod month(int year, int month, String zoneId) {
    final start = TimeZones.fromWallClock(zoneId, year, month);
    final end = TimeZones.fromWallClock(zoneId, year, month + 1);
    return ReportPeriod._(PeriodKind.month, start, end, zoneId);
  }

  static ReportPeriod monthOf(DateTime instant, String zoneId) {
    final w = TimeZones.toWallClock(instant, zoneId);
    return month(w.year, w.month, zoneId);
  }

  static ReportPeriod year(int year, String zoneId) {
    final start = TimeZones.fromWallClock(zoneId, year);
    final end = TimeZones.fromWallClock(zoneId, year + 1);
    return ReportPeriod._(PeriodKind.year, start, end, zoneId);
  }

  /// Inclusive local dates [fromDay]..[toDay] (only y/m/d are used).
  static ReportPeriod custom(DateTime fromDay, DateTime toDay, String zoneId) {
    final start = TimeZones.fromWallClock(zoneId, fromDay.year, fromDay.month, fromDay.day);
    final end = TimeZones.fromWallClock(zoneId, toDay.year, toDay.month, toDay.day + 1);
    return ReportPeriod._(PeriodKind.custom, start, end, zoneId);
  }

  /// Same-length period immediately before this one (month → previous month).
  ReportPeriod previous() {
    final w = TimeZones.toWallClock(startUtc, zoneId);
    return switch (kind) {
      PeriodKind.day => day(startUtc.subtract(const Duration(hours: 1)), zoneId),
      PeriodKind.week => week(startUtc.subtract(const Duration(hours: 1)), zoneId),
      PeriodKind.month => month(w.year, w.month - 1, zoneId),
      PeriodKind.year => year(w.year - 1, zoneId),
      PeriodKind.custom => ReportPeriod._(
          PeriodKind.custom, startUtc.subtract(endUtc.difference(startUtc)), startUtc, zoneId),
    };
  }

  ReportPeriod next() {
    final w = TimeZones.toWallClock(startUtc, zoneId);
    return switch (kind) {
      PeriodKind.day => day(endUtc, zoneId),
      PeriodKind.week => week(endUtc, zoneId),
      PeriodKind.month => month(w.year, w.month + 1, zoneId),
      PeriodKind.year => year(w.year + 1, zoneId),
      PeriodKind.custom =>
        ReportPeriod._(PeriodKind.custom, endUtc, endUtc.add(endUtc.difference(startUtc)), zoneId),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod &&
      other.kind == kind &&
      other.startUtc == startUtc &&
      other.endUtc == endUtc &&
      other.zoneId == zoneId;

  @override
  int get hashCode => Object.hash(kind, startUtc, endUtc, zoneId);

  @override
  String toString() => 'ReportPeriod($kind, $startUtc..$endUtc @ $zoneId)';
}
