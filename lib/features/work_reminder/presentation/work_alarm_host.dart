import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app.dart' show appNavigatorKey;
import '../../../bootstrap/providers.dart';
import '../../../platform/alarm/alarm_platform.dart';
import '../../characters/domain/character_models.dart';
import '../../characters/domain/reaction_engine.dart';
import '../domain/alarm_script.dart';
import '../domain/work_reminder.dart';
import 'alarm_scene.dart';

/// Keeps the platform alarm in sync with the settings and opens the alarm
/// scene when it rings (also when the alarm launched the app).
class WorkAlarmHost extends ConsumerStatefulWidget {
  const WorkAlarmHost({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<WorkAlarmHost> createState() => _WorkAlarmHostState();
}

class _WorkAlarmHostState extends ConsumerState<WorkAlarmHost> {
  StreamSubscription<ActiveAlarm>? _sub;
  Timer? _debounce;
  int? _openFor;

  @override
  void initState() {
    super.initState();
    final platform = ref.read(alarmPlatformProvider);
    _sub = platform.alarms.listen(_open);
    unawaited(_checkActive());
    // Reschedule (with fresh notification text) whenever something that
    // shapes the alarm changes.
    void later() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 400), () => unawaited(_reschedule()));
    }

    ref.listenManual(workReminderSettingsProvider, (_, _) => later(), fireImmediately: true);
    ref.listenManual(loadedCharactersProvider, (_, _) => later());
    ref.listenManual(characterPreferencesProvider, (_, _) => later());
    ref.listenManual(attendanceThisMonthProvider, (_, _) => later());
  }

  @override
  void dispose() {
    _sub?.cancel();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _checkActive() async {
    try {
      final a = await ref.read(alarmPlatformProvider).activeAlarm();
      if (a != null) _open(a);
    } catch (_) {}
  }

  Future<void> _reschedule() async {
    try {
      final repo = ref.read(workReminderRepositoryProvider);
      final s = await repo.settings();
      final texts = <WorkAlarmKind, AlarmText>{};
      if (s.enabled) {
        final now = DateTime.now();
        for (final kind in WorkAlarmKind.values) {
          final at = s.nextFor(kind, now);
          if (at != null) texts[kind] = await notificationText(ref, s, kind, at);
        }
      }
      await ref.read(alarmPlatformProvider).schedule(s, texts);
    } catch (_) {
      // Retried on the next change; never break the app over a reminder.
    }
  }

  void _open(ActiveAlarm a) {
    final id = a.firedAt.millisecondsSinceEpoch;
    if (_openFor == id) return;
    var tries = 0;
    void attempt() {
      final nav = appNavigatorKey.currentState;
      if (nav == null) {
        if (++tries < 50) Timer(const Duration(milliseconds: 100), attempt);
        return;
      }
      _openFor = id;
      unawaited(nav
          .push(PageRouteBuilder<void>(
            opaque: true,
            transitionDuration: const Duration(milliseconds: 250),
            pageBuilder: (_, _, _) => AlarmScene(alarm: a),
            transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
          ))
          .whenComplete(() {
        if (_openFor == id) _openFor = null;
      }));
    }

    attempt();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Loads everything an alarm needs and builds its script.
Future<AlarmScript?> loadAlarmScript(WidgetRef ref, WorkAlarmKind kind, DateTime at, {String? occurrenceId}) async {
  final repo = ref.read(workReminderRepositoryProvider);
  final s = await repo.settings();
  final chars = await ref.read(loadedCharactersProvider.future);
  // One-shot read: the alarm needs the current tier, not a subscription.
  final prefs = await ref.read(characterRepositoryProvider).preferences();
  final month = await repo.month(AttendanceMonth.keyOf(at));
  final c = AlarmScript.pickCharacter(chars, prefs, s.characterKey, at, kind);
  if (c == null) return null;
  final tier = prefs[c.profile.key]?.tier ?? AffectionTier.friendly;
  return AlarmScript.build(
    character: c,
    tier: tier,
    kind: kind,
    risk: month.riskWith(s),
    occurrenceId: occurrenceId ??
        '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}/${kind.code}',
  );
}

/// Notification shown while the app is closed: the character's first line.
Future<AlarmText> notificationText(WidgetRef ref, WorkReminderSettings s, WorkAlarmKind kind, DateTime at) async {
  final office = kind == WorkAlarmKind.clockIn ? s.clockIn : s.clockOut;
  final script = await loadAlarmScript(ref, kind, at);
  final name = script?.character.profile.displayName;
  final first = script?.stages.firstOrNull?.reaction;
  return (
    title: '${kind.label} ${office.format()}${name == null ? '' : ' · $name'}',
    body: first == null ? 'Jangan lupa ${kind.label.toLowerCase()}!' : ReactionEngine.render(first.line.text, first.character.profile),
  );
}
