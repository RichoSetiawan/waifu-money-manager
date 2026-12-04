import 'dart:async';

import 'package:aegis_ledger/features/characters/domain/character_models.dart';
import 'package:aegis_ledger/features/work_reminder/domain/alarm_script.dart';
import 'package:aegis_ledger/features/work_reminder/domain/work_reminder.dart';
import 'package:aegis_ledger/platform/alarm/alarm_platform.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const s = WorkReminderSettings(enabled: true); // 08:00 −15 min, 17:00, Mon–Fri
  // 2026-11-30 is a Monday.
  DateTime d(int day, int h, [int m = 0]) => DateTime(2026, 12, day, h, m);
  final monday = DateTime(2026, 11, 30, 6);

  group('schedule', () {
    test('clock-in rings before office time on workdays only', () {
      expect(s.alarmTime(WorkAlarmKind.clockIn), const ClockTime(7, 45));
      expect(s.nextFor(WorkAlarmKind.clockIn, monday), DateTime(2026, 11, 30, 7, 45));
      expect(s.nextFor(WorkAlarmKind.clockIn, DateTime(2026, 11, 30, 7, 45)), DateTime(2026, 12, 1, 7, 45),
          reason: 'strictly after now');
      // Friday after work → Monday.
      expect(s.nextFor(WorkAlarmKind.clockIn, d(4, 9)), d(7, 7, 45));
      expect(s.nextFor(WorkAlarmKind.clockOut, d(4, 18)), d(7, 17));
    });

    test('the earliest of clock-in and clock-out comes next', () {
      expect(s.nextAlarm(monday), (DateTime(2026, 11, 30, 7, 45), WorkAlarmKind.clockIn));
      expect(s.nextAlarm(DateTime(2026, 11, 30, 12)), (DateTime(2026, 11, 30, 17), WorkAlarmKind.clockOut));
      expect(s.copyWith(clockOutEnabled: false).nextAlarm(DateTime(2026, 11, 30, 12))!.$2, WorkAlarmKind.clockIn);
    });

    test('a lead time crossing midnight rings the evening before the shift', () {
      final early = s.copyWith(clockIn: const ClockTime(0, 10), leadMinutes: 30, workdays: {1});
      // Shift on Monday 7 Dec → alarm Sunday 6 Dec 23:40.
      expect(early.nextFor(WorkAlarmKind.clockIn, d(5, 12)), d(6, 23, 40));
    });

    test('disabled or no workdays → nothing scheduled', () {
      expect(const WorkReminderSettings().nextAlarm(monday), isNull);
      expect(s.copyWith(workdays: {}).nextAlarm(monday), isNull);
    });

    test('settings survive JSON and reject garbage', () {
      final custom = s.copyWith(
        clockIn: const ClockTime(9, 30),
        leadMinutes: 20,
        clockOut: const ClockTime(18, 15),
        outDelayMinutes: 5,
        workdays: {1, 3, 6},
        stageSeconds: 15,
        characterKey: () => 'aegis.fanmade/rapi',
        lateSpThreshold: 5,
      );
      final back = WorkReminderSettings.fromJson(custom.toJson());
      expect(back.toJson(), custom.toJson());
      final junk = WorkReminderSettings.fromJson({
        'clock_in': '25:99',
        'stage_seconds': 100000,
        'workdays': [0, 8, 'x', 2],
        'lead_minutes': -5,
      });
      expect(junk.clockIn, const ClockTime(8, 0));
      expect(junk.stageSeconds, 300);
      expect(junk.workdays, {2});
      expect(junk.leadMinutes, 0);
    });
  });

  group('attendance and notes', () {
    test('SP risk follows the thresholds', () {
      final m = const AttendanceMonth(month: '2026-12', late: 4, absent: 2);
      final r = m.riskWith(s);
      expect(r.lateSp, isTrue);
      expect(r.absentSp, isFalse);
      expect(r.sp, isTrue);
      expect(const AttendanceMonth(month: '2026-12', late: 3).riskWith(s).sp, isFalse);
      expect(const AttendanceMonth(month: '2026-12', absent: 3).riskWith(s).absentSp, isTrue);
      expect(AttendanceMonth.keyOf(DateTime(2026, 1, 5)), '2026-01');
    });

    test('a few late days are mentioned at stages 1 and 3', () {
      const late = AttendanceRisk(hasLate: true);
      expect([for (var i = 0; i < 6; i++) AlarmScript.noteFor(WorkAlarmKind.clockIn, late, i)],
          [null, ReactionContexts.workNoteLate, null, ReactionContexts.workNoteLate, null, null]);
      // Clock-out only talks about absences.
      expect([for (var i = 0; i < 6; i++) AlarmScript.noteFor(WorkAlarmKind.clockOut, late, i)], everyElement(isNull));
      const both = AttendanceRisk(hasLate: true, hasAbsent: true);
      expect(AlarmScript.noteFor(WorkAlarmKind.clockIn, both, 1), ReactionContexts.workNoteLate);
      expect(AlarmScript.noteFor(WorkAlarmKind.clockIn, both, 3), ReactionContexts.workNoteAbsent);
      expect(AlarmScript.noteFor(WorkAlarmKind.clockOut, both, 1), ReactionContexts.workNoteAbsent);
    });

    test('close to an SP it comes up early and often', () {
      const lateSp = AttendanceRisk(lateSp: true, hasLate: true);
      expect([for (var i = 0; i < 6; i++) AlarmScript.noteFor(WorkAlarmKind.clockIn, lateSp, i)],
          [ReactionContexts.workSpLate, null, ReactionContexts.workSpLate, null, ReactionContexts.workSpLate, null]);
      const bothSp = AttendanceRisk(lateSp: true, absentSp: true, hasLate: true, hasAbsent: true);
      expect([for (final i in [0, 2, 4]) AlarmScript.noteFor(WorkAlarmKind.clockIn, bothSp, i)],
          [ReactionContexts.workSpLate, ReactionContexts.workSpAbsent, ReactionContexts.workSpLate]);
      expect(AlarmScript.noteFor(WorkAlarmKind.clockOut, bothSp, 0), ReactionContexts.workSpAbsent);
      expect(AlarmScript.noteFor(WorkAlarmKind.clockOut, lateSp, 0), isNull);
    });
  });

  group('in-app alarm (desktop)', () {
    test('fires once when the alarm time passes, not when it was missed long ago', () async {
      var now = DateTime(2026, 11, 30, 7, 44, 50);
      final p = InAppAlarmPlatform(clock: () => now, tick: const Duration(days: 1));
      final fired = <ActiveAlarm>[];
      final sub = p.alarms.listen(fired.add);
      await p.schedule(s, const {});
      p.check();
      expect(fired, isEmpty);
      now = DateTime(2026, 11, 30, 7, 45, 10);
      p.check();
      await Future<void>.delayed(Duration.zero);
      expect(fired.single.kind, WorkAlarmKind.clockIn);
      expect(await p.activeAlarm(), isNotNull);
      p.check();
      await Future<void>.delayed(Duration.zero);
      expect(fired, hasLength(1), reason: 'still ringing: no duplicate');
      // Asleep through the clock-out alarm by more than 30 minutes.
      await p.stop();
      now = DateTime(2026, 11, 30, 18, 0);
      p.check();
      await Future<void>.delayed(Duration.zero);
      expect(fired, hasLength(1));
      await sub.cancel();
    });

    test('test alarm fires after the delay', () {
      fakeAsync((async) {
        final p = InAppAlarmPlatform(clock: () => DateTime(2026, 12, 2, 10));
        final fired = <ActiveAlarm>[];
        p.alarms.listen(fired.add);
        p.test(WorkAlarmKind.clockOut, const Duration(seconds: 5), (title: 't', body: 'b'));
        async.elapse(const Duration(seconds: 4));
        expect(fired, isEmpty);
        async.elapse(const Duration(seconds: 2));
        expect(fired.single.test, isTrue);
        expect(fired.single.kind, WorkAlarmKind.clockOut);
      });
    });

    test('beep tone is a valid WAV', () {
      final b = InAppAlarmPlatform.beepTone();
      expect(String.fromCharCodes(b.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(b.sublist(8, 12)), 'WAVE');
      expect(b.length, greaterThan(44 + 20000));
    });
  });
}

/// Minimal fake-async runner (avoids a dependency on package:fake_async).
void fakeAsync(void Function(FakeClock async) body) {
  final f = FakeClock();
  runZoned(() => body(f), zoneSpecification: ZoneSpecification(
    createTimer: (self, parent, zone, duration, callback) => f._add(duration, callback),
    scheduleMicrotask: (self, parent, zone, task) => f._micro.add(task),
  ));
}

class FakeClock {
  final _timers = <(Duration, void Function())>[];
  final _micro = <void Function()>[];
  Duration _now = Duration.zero;

  Timer _add(Duration d, void Function() cb) {
    _timers.add((_now + d, cb));
    return _NoopTimer();
  }

  void _flush() {
    while (_micro.isNotEmpty) {
      _micro.removeAt(0)();
    }
  }

  void elapse(Duration d) {
    final until = _now + d;
    _flush();
    while (true) {
      _timers.sort((a, b) => a.$1.compareTo(b.$1));
      if (_timers.isEmpty || _timers.first.$1 > until) break;
      final t = _timers.removeAt(0);
      _now = t.$1;
      t.$2();
      _flush();
    }
    _now = until;
  }
}

class _NoopTimer implements Timer {
  @override
  void cancel() {}
  @override
  bool get isActive => false;
  @override
  int get tick => 0;
}
