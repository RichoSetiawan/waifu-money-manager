/// Minimal time zone support for reporting periods (TDD §6.4).
///
/// v1 ships fixed offsets for zones without DST (all Indonesian zones and
/// a few regional neighbours). This avoids bundling the full tz database.
/// If DST zones are ever needed, replace [TimeZones.offsetOf] with the
/// `timezone` package behind the same API.
abstract final class TimeZones {
  static const defaultZone = 'Asia/Jakarta';

  static const Map<String, Duration> _fixed = {
    'UTC': Duration.zero,
    'Asia/Jakarta': Duration(hours: 7), // WIB
    'Asia/Pontianak': Duration(hours: 7), // WIB
    'Asia/Makassar': Duration(hours: 8), // WITA
    'Asia/Jayapura': Duration(hours: 9), // WIT
    'Asia/Singapore': Duration(hours: 8),
    'Asia/Kuala_Lumpur': Duration(hours: 8),
    'Asia/Bangkok': Duration(hours: 7),
    'Asia/Manila': Duration(hours: 8),
    'Asia/Tokyo': Duration(hours: 9),
  };

  static Iterable<String> get supported => _fixed.keys;

  static bool isSupported(String id) => _fixed.containsKey(id);

  static Duration offsetOf(String id) {
    final o = _fixed[id];
    if (o == null) throw ArgumentError.value(id, 'id', 'Unsupported time zone');
    return o;
  }

  /// Wall-clock fields in [zoneId] for an absolute instant. The returned
  /// DateTime is flagged UTC but its fields represent local wall time.
  static DateTime toWallClock(DateTime instantUtc, String zoneId) =>
      instantUtc.toUtc().add(offsetOf(zoneId));

  /// Absolute UTC instant for local wall-clock fields in [zoneId].
  static DateTime fromWallClock(
    String zoneId,
    int year, [
    int month = 1,
    int day = 1,
    int hour = 0,
    int minute = 0,
  ]) =>
      DateTime.utc(year, month, day, hour, minute).subtract(offsetOf(zoneId));
}
