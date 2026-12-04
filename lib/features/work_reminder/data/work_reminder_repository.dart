import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../domain/work_reminder.dart';

/// Work reminder settings and the monthly attendance record, stored in the
/// encrypted database (part of backups).
class WorkReminderRepository {
  WorkReminderRepository(this._db);
  final AppDatabase _db;

  static const keySettings = 'work_reminder.settings';
  static const keyAttendance = 'work_reminder.attendance';

  Stream<WorkReminderSettings> watchSettings() => _watch(keySettings).map(_decodeSettings);

  Future<WorkReminderSettings> settings() async => _decodeSettings(await _read(keySettings));

  Future<void> saveSettings(WorkReminderSettings s) => _write(keySettings, s.toJson());

  Stream<AttendanceMonth> watchMonth(String month) => _watch(keyAttendance).map((j) => _decodeMonth(j, month));

  Future<AttendanceMonth> month(String month) async => _decodeMonth(await _read(keyAttendance), month);

  /// Sets the counts for [m.month]; keeps the last 24 months.
  Future<void> saveMonth(AttendanceMonth m) async {
    final all = Map<String, Object?>.from(await _read(keyAttendance) ?? const {});
    all[m.month] = {'late': m.late, 'absent': m.absent};
    final keys = all.keys.toList()..sort();
    for (final k in keys.take((keys.length - 24).clamp(0, keys.length))) {
      all.remove(k);
    }
    await _write(keyAttendance, all);
  }

  Future<void> addLate(DateTime day) async {
    final m = await month(AttendanceMonth.keyOf(day));
    await saveMonth(m.copyWith(late: m.late + 1));
  }

  Future<void> addAbsent(DateTime day) async {
    final m = await month(AttendanceMonth.keyOf(day));
    await saveMonth(m.copyWith(absent: m.absent + 1));
  }

  static WorkReminderSettings _decodeSettings(Map<String, Object?>? j) =>
      j == null ? const WorkReminderSettings() : WorkReminderSettings.fromJson(j);

  static AttendanceMonth _decodeMonth(Map<String, Object?>? j, String month) {
    final m = j?[month];
    if (m is! Map) return AttendanceMonth(month: month);
    int n(Object? v) => v is num ? v.toInt().clamp(0, 31) : 0;
    return AttendanceMonth(month: month, late: n(m['late']), absent: n(m['absent']));
  }

  Stream<Map<String, Object?>?> _watch(String key) =>
      (_db.select(_db.appSettings)..where((s) => s.key.equals(key))).watchSingleOrNull().map((r) => _decode(r?.valueJson));

  Future<Map<String, Object?>?> _read(String key) async =>
      _decode((await (_db.select(_db.appSettings)..where((s) => s.key.equals(key))).getSingleOrNull())?.valueJson);

  static Map<String, Object?>? _decode(String? json) {
    if (json == null) return null;
    try {
      final v = jsonDecode(json);
      return v is Map ? v.cast<String, Object?>() : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(String key, Object value) => _db.into(_db.appSettings).insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          key: key,
          valueJson: jsonEncode(value),
          updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
        ),
      );
}
