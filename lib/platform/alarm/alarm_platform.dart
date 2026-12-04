import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../features/work_reminder/domain/work_reminder.dart';

/// An alarm that is ringing (or rang while the app was closed).
class ActiveAlarm {
  const ActiveAlarm({required this.kind, required this.firedAt, this.test = false});
  final WorkAlarmKind kind;
  final DateTime firedAt;
  final bool test;

  /// Identifies this occurrence (seeds the dialogue variants).
  String get occurrenceId =>
      '${firedAt.year}-${firedAt.month.toString().padLeft(2, '0')}-${firedAt.day.toString().padLeft(2, '0')}/${kind.code}';
}

class AlarmPermissions {
  const AlarmPermissions({this.notifications = true, this.fullScreen = true, this.exactAlarm = true});
  final bool notifications;
  final bool fullScreen;
  final bool exactAlarm;
  bool get all => notifications && fullScreen && exactAlarm;
}

/// Notification text shown while the app is closed.
typedef AlarmText = ({String title, String body});

/// Schedules and rings the work alarm.
abstract interface class AlarmPlatform {
  /// Alarms that fire while the app runs, or that opened the app.
  Stream<ActiveAlarm> get alarms;

  /// The alarm still waiting to be dismissed, if any.
  Future<ActiveAlarm?> activeAlarm();

  Future<void> schedule(WorkReminderSettings s, Map<WorkAlarmKind, AlarmText> texts);

  /// Fires a one-off alarm after [delay] (works with the app closed).
  Future<void> test(WorkAlarmKind kind, Duration delay, AlarmText text);

  /// The scene took over: loop the alarm sound (or only vibrate when the
  /// phone is on silent/vibrate). Returns true when vibrating only.
  Future<bool> startRinging();

  /// Pauses the alarm tone while the character speaks (true) / resumes.
  Future<void> duck(bool on);

  /// The app went to the background with the alarm still on: hand the
  /// ringing back to an insistent notification.
  Future<void> backgrounded();

  /// Dismissed: stop sound, vibration and notification.
  Future<void> stop();

  Future<AlarmPermissions> permissions();

  /// `notifications` | `full_screen` | `exact_alarm`.
  Future<void> requestPermission(String which);

  /// Whether alarms ring with the app closed (Android) or only while it is
  /// open (desktop).
  bool get ringsWhenClosed;
}

/// Android: AlarmManager.setAlarmClock + full-screen notification, native
/// looping alarm sound and vibration (MainActivity / AlarmReceiver).
class AndroidAlarmPlatform implements AlarmPlatform {
  AndroidAlarmPlatform() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAlarm') {
        final a = _decode(call.arguments);
        if (a != null) _alarms.add(a);
      }
      return null;
    });
  }

  static const _channel = MethodChannel('aegis/alarm');
  final _alarms = StreamController<ActiveAlarm>.broadcast();

  static ActiveAlarm? _decode(Object? raw) {
    if (raw is! Map) return null;
    final kind = WorkAlarmKind.fromCode(raw['kind'] as String?);
    final at = raw['firedAt'];
    if (kind == null || at is! int) return null;
    return ActiveAlarm(kind: kind, firedAt: DateTime.fromMillisecondsSinceEpoch(at), test: raw['test'] == true);
  }

  @override
  bool get ringsWhenClosed => true;

  @override
  Stream<ActiveAlarm> get alarms => _alarms.stream;

  @override
  Future<ActiveAlarm?> activeAlarm() async => _decode(await _channel.invokeMethod<Object?>('getActiveAlarm'));

  @override
  Future<void> schedule(WorkReminderSettings s, Map<WorkAlarmKind, AlarmText> texts) =>
      _channel.invokeMethod<void>('configure', {
        'enabled': s.enabled,
        'workdays': s.workdays.toList(),
        for (final k in WorkAlarmKind.values) ...{
          '${k.code}Enabled': s.kindEnabled(k),
          '${k.code}Minutes': k == WorkAlarmKind.clockIn
              ? s.clockIn.minutes - s.leadMinutes
              : s.clockOut.minutes + s.outDelayMinutes,
          '${k.code}Title': texts[k]?.title ?? k.label,
          '${k.code}Body': texts[k]?.body ?? '',
        },
      });

  @override
  Future<void> test(WorkAlarmKind kind, Duration delay, AlarmText text) => _channel.invokeMethod<void>('test', {
        'kind': kind.code,
        'delayMs': delay.inMilliseconds,
        'title': text.title,
        'body': text.body,
      });

  @override
  Future<bool> startRinging() async => await _channel.invokeMethod<bool>('ring') ?? false;

  @override
  Future<void> duck(bool on) => _channel.invokeMethod<void>('duck', {'on': on});

  @override
  Future<void> backgrounded() => _channel.invokeMethod<void>('backgrounded');

  @override
  Future<void> stop() => _channel.invokeMethod<void>('stop');

  @override
  Future<AlarmPermissions> permissions() async {
    final m = await _channel.invokeMapMethod<String, Object?>('permissions') ?? const {};
    return AlarmPermissions(
      notifications: m['notifications'] != false,
      fullScreen: m['full_screen'] != false,
      exactAlarm: m['exact_alarm'] != false,
    );
  }

  @override
  Future<void> requestPermission(String which) => _channel.invokeMethod<void>('requestPermission', {'which': which});
}

/// Desktop (and tests): checks the schedule while the app is open and
/// loops a synthesized beep. Nothing rings while the app is closed.
class InAppAlarmPlatform implements AlarmPlatform {
  InAppAlarmPlatform({DateTime Function()? clock, Duration tick = const Duration(seconds: 15)})
      : _clock = clock ?? DateTime.now,
        _tick = tick;

  final DateTime Function() _clock;
  final Duration _tick;
  final _alarms = StreamController<ActiveAlarm>.broadcast();
  WorkReminderSettings _settings = const WorkReminderSettings();
  Timer? _timer;
  Timer? _testTimer;
  DateTime? _checkedUntil;
  ActiveAlarm? _active;
  AudioPlayer? _player;

  @override
  bool get ringsWhenClosed => false;

  @override
  Stream<ActiveAlarm> get alarms => _alarms.stream;

  @override
  Future<ActiveAlarm?> activeAlarm() async => _active;

  @override
  Future<void> schedule(WorkReminderSettings s, Map<WorkAlarmKind, AlarmText> texts) async {
    _settings = s;
    _checkedUntil ??= _clock();
    _timer?.cancel();
    if (!s.enabled) return;
    _timer = Timer.periodic(_tick, (_) => check());
  }

  /// Fires any alarm due since the last check (public for tests).
  void check() {
    final now = _clock();
    final from = _checkedUntil ?? now;
    _checkedUntil = now;
    final next = _settings.nextAlarm(from.subtract(const Duration(milliseconds: 1)));
    if (next == null || next.$1.isAfter(now)) return;
    // Missed by more than 30 minutes (computer asleep): don't ring late.
    if (now.difference(next.$1) > const Duration(minutes: 30)) return;
    _fire(ActiveAlarm(kind: next.$2, firedAt: next.$1));
  }

  void _fire(ActiveAlarm a) {
    if (_active != null) return;
    _active = a;
    _alarms.add(a);
  }

  @override
  Future<void> test(WorkAlarmKind kind, Duration delay, AlarmText text) async {
    _testTimer?.cancel();
    _testTimer = Timer(delay, () => _fire(ActiveAlarm(kind: kind, firedAt: _clock(), test: true)));
  }

  @override
  Future<bool> startRinging() async {
    try {
      final player = _player ??= AudioPlayer();
      final file = File('${Directory.systemTemp.path}${Platform.pathSeparator}aegis_alarm_tone.wav');
      if (!file.existsSync()) file.writeAsBytesSync(beepTone());
      await player.setLoopMode(LoopMode.one);
      await player.setVolume(0.9);
      await player.setFilePath(file.path);
      unawaited(player.play());
    } catch (_) {
      // No audio on this platform: the scene still shows.
    }
    return false;
  }

  @override
  Future<void> duck(bool on) async {
    try {
      final p = _player;
      if (p == null) return;
      on ? await p.pause() : unawaited(p.play());
    } catch (_) {}
  }

  @override
  Future<void> backgrounded() async {}

  @override
  Future<void> stop() async {
    _active = null;
    try {
      await _player?.stop();
    } catch (_) {}
  }

  @override
  Future<AlarmPermissions> permissions() async => const AlarmPermissions();

  @override
  Future<void> requestPermission(String which) async {}

  /// Two short beeps and a pause (≈1.2 s, loops), 16-bit mono WAV.
  static Uint8List beepTone({int rate = 22050}) {
    final n = (rate * 1.2).round();
    final pcm = Int16List(n);
    for (var i = 0; i < n; i++) {
      final t = i / rate;
      final on = (t < 0.16) || (t > 0.26 && t < 0.42);
      if (!on) continue;
      final local = t < 0.16 ? t : t - 0.26;
      final env = math.min(1.0, math.min(local, 0.16 - local) * 80);
      pcm[i] = (math.sin(2 * math.pi * 880 * t) * 0.55 * env * 32767).round();
    }
    final b = BytesBuilder();
    void u32(int v) => b.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());
    void u16(int v) => b.add((ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List());
    b.add('RIFF'.codeUnits);
    u32(36 + n * 2);
    b.add('WAVEfmt '.codeUnits);
    u32(16);
    u16(1);
    u16(1);
    u32(rate);
    u32(rate * 2);
    u16(2);
    u16(16);
    b.add('data'.codeUnits);
    u32(n * 2);
    b.add(pcm.buffer.asUint8List());
    return b.toBytes();
  }
}
