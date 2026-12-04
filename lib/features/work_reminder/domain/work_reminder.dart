/// Work attendance reminder: an alarm before clock-in and at clock-out,
/// voiced by a character who gets more insistent the longer it rings.
library;

enum WorkAlarmKind {
  clockIn('in', 'Absen masuk'),
  clockOut('out', 'Absen pulang');

  const WorkAlarmKind(this.code, this.label);

  /// Used in dialogue contexts (`work_in_0`) and the platform channel.
  final String code;
  final String label;

  static WorkAlarmKind? fromCode(String? code) => values.where((k) => k.code == code).firstOrNull;
}

/// Wall-clock time of day (device local time).
class ClockTime implements Comparable<ClockTime> {
  const ClockTime(this.hour, this.minute)
      : assert(hour >= 0 && hour < 24),
        assert(minute >= 0 && minute < 60);

  final int hour;
  final int minute;

  int get minutes => hour * 60 + minute;

  static ClockTime fromMinutes(int m) {
    final v = m % (24 * 60);
    return ClockTime(v ~/ 60, v % 60);
  }

  static ClockTime? tryParse(Object? s) {
    if (s is! String) return null;
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(s);
    if (m == null) return null;
    final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
    if (h > 23 || min > 59) return null;
    return ClockTime(h, min);
  }

  String format() => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  int compareTo(ClockTime other) => minutes.compareTo(other.minutes);

  @override
  bool operator ==(Object other) => other is ClockTime && other.minutes == minutes;

  @override
  int get hashCode => minutes;

  @override
  String toString() => format();
}

class WorkReminderSettings {
  const WorkReminderSettings({
    this.enabled = false,
    this.clockInEnabled = true,
    this.clockOutEnabled = true,
    this.clockIn = const ClockTime(8, 0),
    this.leadMinutes = 15,
    this.clockOut = const ClockTime(17, 0),
    this.outDelayMinutes = 0,
    this.workdays = const {1, 2, 3, 4, 5},
    this.stageSeconds = 30,
    this.characterKey,
    this.lateSpThreshold = 4,
    this.absentSpThreshold = 3,
  });

  final bool enabled;
  final bool clockInEnabled;
  final bool clockOutEnabled;

  /// Office clock-in time; the alarm rings [leadMinutes] before it.
  final ClockTime clockIn;
  final int leadMinutes;

  /// Office clock-out time; the alarm rings [outDelayMinutes] after it.
  final ClockTime clockOut;
  final int outDelayMinutes;

  /// ISO weekdays (1 = Monday … 7 = Sunday).
  final Set<int> workdays;

  /// Pause between the end of one escalation stage and the next.
  final int stageSeconds;

  /// Character who reminds you; null = rotate through the enabled roster.
  final String? characterKey;

  /// "SP" (surat peringatan) risk thresholds per calendar month.
  final int lateSpThreshold;
  final int absentSpThreshold;

  static const stageOptions = [10, 15, 20, 30, 45, 60];
  static const leadOptions = [0, 5, 10, 15, 20, 30, 45, 60];
  static const delayOptions = [0, 5, 10, 15, 30];

  ClockTime alarmTime(WorkAlarmKind kind) => switch (kind) {
        WorkAlarmKind.clockIn => ClockTime.fromMinutes(clockIn.minutes - leadMinutes),
        WorkAlarmKind.clockOut => ClockTime.fromMinutes(clockOut.minutes + outDelayMinutes),
      };

  bool kindEnabled(WorkAlarmKind kind) => switch (kind) {
        WorkAlarmKind.clockIn => clockInEnabled,
        WorkAlarmKind.clockOut => clockOutEnabled,
      };

  /// Next alarm strictly after [now] (local time), or null when disabled.
  (DateTime, WorkAlarmKind)? nextAlarm(DateTime now) {
    if (!enabled || workdays.isEmpty) return null;
    (DateTime, WorkAlarmKind)? best;
    for (final kind in WorkAlarmKind.values) {
      if (!kindEnabled(kind)) continue;
      final at = nextFor(kind, now);
      if (at != null && (best == null || at.isBefore(best.$1))) best = (at, kind);
    }
    return best;
  }

  /// Next occurrence of [kind]'s alarm strictly after [now] on a workday.
  /// The clock-in alarm may fall on the previous calendar day when the
  /// lead time crosses midnight; the workday is that of the shift.
  DateTime? nextFor(WorkAlarmKind kind, DateTime now) {
    if (!enabled || workdays.isEmpty || !kindEnabled(kind)) return null;
    final base = kind == WorkAlarmKind.clockIn ? clockIn.minutes - leadMinutes : clockOut.minutes + outDelayMinutes;
    for (var d = -1; d <= 8; d++) {
      final shift = DateTime(now.year, now.month, now.day + d);
      if (!workdays.contains(shift.weekday)) continue;
      final at = DateTime(shift.year, shift.month, shift.day, 0, base);
      if (at.isAfter(now)) return at;
    }
    return null;
  }

  WorkReminderSettings copyWith({
    bool? enabled,
    bool? clockInEnabled,
    bool? clockOutEnabled,
    ClockTime? clockIn,
    int? leadMinutes,
    ClockTime? clockOut,
    int? outDelayMinutes,
    Set<int>? workdays,
    int? stageSeconds,
    String? Function()? characterKey,
    int? lateSpThreshold,
    int? absentSpThreshold,
  }) =>
      WorkReminderSettings(
        enabled: enabled ?? this.enabled,
        clockInEnabled: clockInEnabled ?? this.clockInEnabled,
        clockOutEnabled: clockOutEnabled ?? this.clockOutEnabled,
        clockIn: clockIn ?? this.clockIn,
        leadMinutes: leadMinutes ?? this.leadMinutes,
        clockOut: clockOut ?? this.clockOut,
        outDelayMinutes: outDelayMinutes ?? this.outDelayMinutes,
        workdays: workdays ?? this.workdays,
        stageSeconds: stageSeconds ?? this.stageSeconds,
        characterKey: characterKey != null ? characterKey() : this.characterKey,
        lateSpThreshold: lateSpThreshold ?? this.lateSpThreshold,
        absentSpThreshold: absentSpThreshold ?? this.absentSpThreshold,
      );

  Map<String, Object?> toJson() => {
        'enabled': enabled,
        'clock_in_enabled': clockInEnabled,
        'clock_out_enabled': clockOutEnabled,
        'clock_in': clockIn.format(),
        'lead_minutes': leadMinutes,
        'clock_out': clockOut.format(),
        'out_delay_minutes': outDelayMinutes,
        'workdays': (workdays.toList()..sort()),
        'stage_seconds': stageSeconds,
        'character_key': characterKey,
        'late_sp_threshold': lateSpThreshold,
        'absent_sp_threshold': absentSpThreshold,
      };

  static WorkReminderSettings fromJson(Map<String, Object?> j) {
    const d = WorkReminderSettings();
    int clampInt(Object? v, int def, int lo, int hi) => v is num ? v.toInt().clamp(lo, hi) : def;
    final days = j['workdays'];
    return WorkReminderSettings(
      enabled: j['enabled'] as bool? ?? d.enabled,
      clockInEnabled: j['clock_in_enabled'] as bool? ?? d.clockInEnabled,
      clockOutEnabled: j['clock_out_enabled'] as bool? ?? d.clockOutEnabled,
      clockIn: ClockTime.tryParse(j['clock_in']) ?? d.clockIn,
      leadMinutes: clampInt(j['lead_minutes'], d.leadMinutes, 0, 180),
      clockOut: ClockTime.tryParse(j['clock_out']) ?? d.clockOut,
      outDelayMinutes: clampInt(j['out_delay_minutes'], d.outDelayMinutes, 0, 180),
      workdays: days is List ? {for (final x in days) if (x is int && x >= 1 && x <= 7) x} : d.workdays,
      stageSeconds: clampInt(j['stage_seconds'], d.stageSeconds, 5, 300),
      characterKey: j['character_key'] as String?,
      lateSpThreshold: clampInt(j['late_sp_threshold'], d.lateSpThreshold, 1, 31),
      absentSpThreshold: clampInt(j['absent_sp_threshold'], d.absentSpThreshold, 1, 31),
    );
  }
}

/// Late arrivals and absences in one calendar month.
class AttendanceMonth {
  const AttendanceMonth({required this.month, this.late = 0, this.absent = 0});

  /// `YYYY-MM`.
  final String month;
  final int late;
  final int absent;

  static String keyOf(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  AttendanceMonth copyWith({int? late, int? absent}) =>
      AttendanceMonth(month: month, late: (late ?? this.late).clamp(0, 31), absent: (absent ?? this.absent).clamp(0, 31));

  AttendanceRisk riskWith(WorkReminderSettings s) => AttendanceRisk(
        lateSp: late >= s.lateSpThreshold,
        absentSp: absent >= s.absentSpThreshold,
        hasLate: late > 0,
        hasAbsent: absent > 0,
      );
}

/// How worried the character should be about the month's record.
class AttendanceRisk {
  const AttendanceRisk({this.lateSp = false, this.absentSp = false, this.hasLate = false, this.hasAbsent = false});
  final bool lateSp;
  final bool absentSp;
  final bool hasLate;
  final bool hasAbsent;

  bool get sp => lateSp || absentSp;
  bool get any => hasLate || hasAbsent;
}
