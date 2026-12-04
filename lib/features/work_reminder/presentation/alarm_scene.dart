import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../bootstrap/providers.dart';
import '../../../platform/alarm/alarm_platform.dart';
import '../../characters/domain/character_models.dart';
import '../../characters/presentation/reaction_voice.dart';
import '../../characters/presentation/scene_widgets.dart';
import '../domain/alarm_script.dart';
import '../domain/work_reminder.dart';
import 'work_alarm_host.dart';

/// Full-screen alarm: the character reminds you to clock in/out and gets
/// more insistent each stage (reminder → advice → worried → annoyed →
/// angry → furious and sulking). It keeps ringing until you confirm.
class AlarmScene extends ConsumerStatefulWidget {
  const AlarmScene({super.key, required this.alarm});
  final ActiveAlarm alarm;

  @override
  ConsumerState<AlarmScene> createState() => _AlarmSceneState();
}

class _AlarmSceneState extends ConsumerState<AlarmScene> with TickerProviderStateMixin {
  late final AnimationController _type = AnimationController(vsync: this);
  late final AnimationController _blink =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true);
  late final AppLifecycleListener _life;
  AlarmScript? _script;
  bool _loading = true;
  int _stage = 0;
  Reaction? _shown;
  bool _dismissed = false;
  bool _vibrateOnly = false;
  bool _hidden = false;
  int _run = 0;
  Timer? _next;
  WorkReminderSettings _settings = const WorkReminderSettings();

  AlarmPlatform get _platform => ref.read(alarmPlatformProvider);

  // Read here, not from timers (see ReactionOverlay).
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onHide: () {
        if (_dismissed || _hidden) return;
        _hidden = true;
        // Still ringing: hand over to the insistent notification.
        unawaited(ref.read(voicePlayerProvider).stop());
        unawaited(_platform.backgrounded());
      },
      onShow: () {
        if (_dismissed || !_hidden) return;
        _hidden = false;
        unawaited(_ring());
      },
    );
    unawaited(_start());
  }

  @override
  void dispose() {
    _run++;
    _next?.cancel();
    _life.dispose();
    _type.dispose();
    _blink.dispose();
    if (!_dismissed) unawaited(_platform.stop());
    super.dispose();
  }

  Future<void> _ring() async {
    try {
      final v = await _platform.startRinging();
      if (mounted) setState(() => _vibrateOnly = v);
    } catch (_) {}
  }

  Future<void> _start() async {
    unawaited(_ring());
    try {
      _settings = await ref.read(workReminderRepositoryProvider).settings();
      _script = await loadAlarmScript(ref, widget.alarm.kind, widget.alarm.firedAt,
          occurrenceId: widget.alarm.test ? 'test/${widget.alarm.firedAt.millisecondsSinceEpoch}' : widget.alarm.occurrenceId);
    } catch (_) {
      _script = null; // falls back to a plain alarm screen
    }
    if (!mounted) return;
    setState(() => _loading = false);
    final stages = _script?.stages ?? const [];
    if (stages.isEmpty) return;
    // Opened late (e.g. from the notification): pick up where the
    // character would be by now instead of starting over politely.
    final elapsed = DateTime.now().difference(widget.alarm.firedAt).inSeconds;
    final perStage = _settings.stageSeconds + 8;
    _play((elapsed ~/ perStage).clamp(0, stages.length - 1));
  }

  void _play(int i) {
    final stages = _script!.stages;
    final run = ++_run;
    final r = stages[i].reaction;
    setState(() {
      _stage = i;
      _shown = r;
    });
    _startTyping(r.text);
    unawaited(() async {
      // Phone on silent/vibrate: subtitles and vibration only. Otherwise
      // the alarm tone pauses while the character speaks (on the alarm
      // stream, as loud as the alarm) so the voice is not drowned out.
      if (!_vibrateOnly) {
        await _platform.duck(true).catchError((_) {});
        await speakReaction(ref, r,
            alarm: true, isCurrent: () => mounted && run == _run && !_dismissed && !_hidden);
        if (mounted && run == _run && !_dismissed && !_hidden) await _platform.duck(false).catchError((_) {});
      }
      // Wait for the text too, then the configured pause.
      while (mounted && run == _run && _type.value < 1) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (!mounted || run != _run || _dismissed || i >= stages.length - 1) return;
      _next = Timer(Duration(seconds: _settings.stageSeconds), () {
        if (mounted && run == _run && !_dismissed) _play(i + 1);
      });
    }());
  }

  void _startTyping(String text) {
    _type
      ..duration = Duration(milliseconds: (text.length * 28).clamp(300, 3500))
      ..value = 0;
    if (_reduceMotion) {
      _type.value = 1;
    } else {
      _type.forward();
    }
  }

  /// [late]/[absent]: record today in the monthly attendance.
  Future<void> _dismiss({bool late = false, bool absent = false}) async {
    if (_dismissed) return;
    _run++;
    _next?.cancel();
    setState(() => _dismissed = true);
    unawaited(ref.read(voicePlayerProvider).stop());
    await _platform.stop().catchError((_) {});
    final repo = ref.read(workReminderRepositoryProvider);
    if (late) await repo.addLate(widget.alarm.firedAt);
    if (absent) await repo.addAbsent(widget.alarm.firedAt);
    final done = _script?.done;
    if (!mounted) return;
    if (done == null || absent) {
      Navigator.of(context).pop();
      return;
    }
    final run = ++_run;
    setState(() => _shown = done);
    _startTyping(done.text);
    if (!_vibrateOnly) unawaited(speakReaction(ref, done, alarm: true, isCurrent: () => mounted && run == _run));
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.alarm.kind;
    final office = kind == WorkAlarmKind.clockIn ? _settings.clockIn : _settings.clockOut;
    final media = MediaQuery.of(context);
    final textTheme = Theme.of(context).textTheme;
    final r = _shown;

    final Widget footer;
    if (_dismissed) {
      footer = Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Tutup')),
        ),
      );
    } else {
      footer = Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton.icon(
            icon: Icon(kind == WorkAlarmKind.clockIn ? Icons.login : Icons.logout),
            onPressed: () => _dismiss(),
            label: Text(kind == WorkAlarmKind.clockIn ? 'Oke, aku absen sekarang!' : 'Oke, aku absen pulang!'),
          ),
          if (kind == WorkAlarmKind.clockIn)
            Row(children: [
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white70),
                  onPressed: () => _dismiss(late: true),
                  child: const Text('Aku telat'),
                ),
              ),
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white70),
                  onPressed: () => _dismiss(absent: true),
                  child: const Text('Hari ini tidak masuk'),
                ),
              ),
            ]),
        ]),
      );
    }

    final header = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: const Color(0x8C000000), borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('${kind.label} · ${office.format()}${widget.alarm.test ? ' (uji)' : ''}',
                style: textTheme.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
            if (!_dismissed)
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                for (var i = 0; i < (_script?.stages.length ?? 0); i++)
                  Container(
                    margin: const EdgeInsets.only(right: 4, top: 6),
                    width: 14,
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= _stage ? Color.lerp(Colors.amber, Colors.redAccent, i / 5) : Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                if (_vibrateOnly)
                  Padding(
                    padding: const EdgeInsets.only(left: 6, top: 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.vibration, color: Colors.white70, size: 16),
                      Text(' Mode getar', style: textTheme.labelSmall?.copyWith(color: Colors.white70)),
                    ]),
                  ),
              ]),
          ]),
          ),
        ),
      ),
      const SizedBox(width: 8),
      const SceneMuteButton(),
    ]);

    Widget body;
    if (_loading) {
      body = const ColoredBox(color: Color(0xFF101018), child: Center(child: CircularProgressIndicator()));
    } else if (r == null) {
      // No character can speak (packs missing/disabled): a plain alarm.
      body = ColoredBox(
        color: const Color(0xFF101018),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.alarm, color: Colors.white, size: 72),
              const SizedBox(height: 16),
              Text('Waktunya ${kind.label.toLowerCase()} (${office.format()})',
                  textAlign: TextAlign.center, style: textTheme.headlineSmall?.copyWith(color: Colors.white)),
              const SizedBox(height: 24),
              Theme(data: ThemeData.dark(), child: footer),
            ]),
          ),
        ),
      );
    } else {
      final p = r.character.profile;
      body = GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Tapping the scene only finishes the typing; the alarm stops with
        // the button.
        onTap: () {
          if (_type.value < 1) _type.value = 1;
        },
        child: Stack(fit: StackFit.expand, children: [
          SceneBackdrop(profile: p),
          Positioned(
            left: 0,
            right: 0,
            bottom: 70,
            top: media.padding.top + 64,
            child: SceneCharacter(character: r.character, expression: r.expression),
          ),
          Positioned(top: media.padding.top + 8, left: 12, right: 8, child: header),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + media.padding.bottom),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: Semantics(
                  liveRegion: true,
                  child: SceneDialogueBox(profile: p, text: r.text, typing: _type, blink: _blink, footer: footer),
                ),
              ),
            ),
          ),
        ]),
      );
    }

    return PopScope(
      // Like a real alarm: Back does not silence it.
      canPop: _dismissed,
      child: Material(type: MaterialType.transparency, child: body),
    );
  }
}
