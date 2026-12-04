import 'dart:convert';


import '../../../core/database/app_database.dart';
import '../../../core/time/time_zones.dart';

/// Non-secret local preferences, stored in the (encrypted) database so they
/// are part of backups. Secrets never go here (TDD §4).
class SettingsRepository {
  SettingsRepository(this._db);
  final AppDatabase _db;

  static const keyTimezone = 'reporting.timezone';
  static const keyDefaultCurrency = 'ledger.default_currency';
  static const keySecureScreen = 'security.secure_screen';
  static const keyHideBalances = 'privacy.hide_balances';

  /// Privacy screen (Android FLAG_SECURE). Default on: this is a finance app.
  Stream<bool> watchSecureScreen() => watchRaw(keySecureScreen).map((v) => v != 'off');

  Future<void> setSecureScreen(bool on) => writeRaw(keySecureScreen, on ? 'on' : 'off');

  /// "Eye" toggle: balances and summaries shown as `Rp ••••••`. Default off.
  Stream<bool> watchHideBalances() => watchRaw(keyHideBalances).map((v) => v == 'on');

  Future<void> setHideBalances(bool on) => writeRaw(keyHideBalances, on ? 'on' : 'off');

  Stream<String?> watchRaw(String key) =>
      (_db.select(_db.appSettings)..where((s) => s.key.equals(key)))
          .watchSingleOrNull()
          .map((r) => r == null ? null : jsonDecode(r.valueJson) as String?);

  Future<String?> readRaw(String key) async {
    final r = await (_db.select(_db.appSettings)..where((s) => s.key.equals(key))).getSingleOrNull();
    return r == null ? null : jsonDecode(r.valueJson) as String?;
  }

  Future<void> writeRaw(String key, String value) => _db.into(_db.appSettings).insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          key: key,
          valueJson: jsonEncode(value),
          updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
        ),
      );

  Stream<String> watchTimezone() => watchRaw(keyTimezone)
      .map((v) => (v != null && TimeZones.isSupported(v)) ? v : TimeZones.defaultZone);

  Future<void> setTimezone(String zoneId) {
    if (!TimeZones.isSupported(zoneId)) throw ArgumentError.value(zoneId, 'zoneId');
    return writeRaw(keyTimezone, zoneId);
  }
}
