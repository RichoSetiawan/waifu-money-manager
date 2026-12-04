import 'dart:async';
import 'dart:io';

import 'package:aegis_ledger/bootstrap/providers.dart';
import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/features/characters/data/pack_store.dart';
import 'package:aegis_ledger/features/characters/domain/character_models.dart';
import 'package:aegis_ledger/features/characters/presentation/scene_widgets.dart';
import 'package:aegis_ledger/features/work_reminder/data/work_reminder_repository.dart';
import 'package:aegis_ledger/features/work_reminder/domain/work_reminder.dart';
import 'package:aegis_ledger/features/work_reminder/presentation/alarm_scene.dart';
import 'package:aegis_ledger/platform/alarm/alarm_platform.dart';
import 'package:aegis_ledger/platform/audio/voice_player.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Voice implements VoicePlayer {
  final played = <String>[];
  @override
  Future<void> play(String filePath, {required double volume, bool alarm = false}) async => played.add(filePath);
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

class _Alarm implements AlarmPlatform {
  final calls = <String>[];
  @override
  Stream<ActiveAlarm> get alarms => const Stream.empty();
  @override
  Future<ActiveAlarm?> activeAlarm() async => null;
  @override
  Future<void> schedule(WorkReminderSettings s, Map<WorkAlarmKind, AlarmText> texts) async => calls.add('schedule');
  @override
  Future<void> test(WorkAlarmKind kind, Duration delay, AlarmText text) async {}
  @override
  Future<bool> startRinging() async {
    calls.add('ring');
    return true;
  }

  @override
  Future<void> duck(bool on) async {}
  @override
  Future<void> backgrounded() async => calls.add('backgrounded');
  @override
  Future<void> stop() async => calls.add('stop');
  @override
  Future<AlarmPermissions> permissions() async => const AlarmPermissions();
  @override
  Future<void> requestPermission(String which) async {}
  @override
  bool get ringsWhenClosed => true;
}

void main() {
  testWidgets('the alarm escalates every stage, ignores Back, and records a late arrival', (tester) async {
    final db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    final packs = Directory.systemTemp.createTempSync('aegis_alarm_packs_');
    addTearDown(() => packs.deleteSync(recursive: true));
    final alarm = _Alarm();
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final repo = WorkReminderRepository(db);
    late String rapiKey;
    await tester.runAsync(() async {
      final store = PackStore(db, root: packs);
      await store.ensureBundled(File('assets/packs/aegis_fanmade.zip').readAsBytesSync());
      final chars = [for (final p in await store.loadEnabled()) ...p.pack.characters];
      rapiKey = chars.firstWhere((c) => c.profile.id == 'rapi').profile.key;
      await repo.saveSettings(WorkReminderSettings(enabled: true, stageSeconds: 5, characterKey: rapiKey));
    });

    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        packsRootProvider.overrideWithValue(packs),
        bundledPackAssetProvider.overrideWithValue(null),
        voicePlayerProvider.overrideWithValue(_Voice()),
        alarmPlatformProvider.overrideWithValue(alarm),
        // DB streams never emit inside the widget test's fake clock.
        characterSettingsProvider.overrideWith((ref) => Stream.value(const CharacterSettings())),
      ],
      child: MaterialApp(home: Consumer(builder: (context, ref, _) => const SizedBox.shrink())),
    ));
    final container = ProviderScope.containerOf(tester.element(find.byType(Consumer)));
    // Load packs and preferences outside the fake clock (real file I/O).
    await tester.runAsync(() => container.read(loadedCharactersProvider.future));
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(nav.push(MaterialPageRoute<void>(
        builder: (_) => AlarmScene(alarm: ActiveAlarm(kind: WorkAlarmKind.clockIn, firedAt: DateTime.now())))));

    Future<void> settle([int rounds = 8]) async {
      for (var i = 0; i < rounds; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    String? shown() {
      final f = find.byType(SceneDialogueBox);
      return f.evaluate().isEmpty ? null : tester.widget<SceneDialogueBox>(f).text;
    }

    for (var i = 0; i < 300 && shown() == null; i++) {
      await settle(1);
    }
    final first = shown();
    expect(first, isNotNull);
    expect(first, contains('Commander'));
    expect(alarm.calls, contains('ring'));
    expect(find.text(' Mode getar'), findsOneWidget, reason: 'silent phone → vibrate');

    // Typing (≤ 3.5 s) + 5 s pause → next stage, and so on.
    final seen = <String>{first!};
    for (var round = 0; round < 6; round++) {
      for (var i = 0; i < 10; i++) {
        await settle(1);
        await tester.pump(const Duration(seconds: 1));
      }
      final t = shown();
      if (t != null) seen.add(t);
    }
    expect(seen.length, greaterThanOrEqualTo(4), reason: 'escalated through several stages: $seen');

    // Back does not silence the alarm.
    await tester.binding.handlePopRoute();
    await settle(2);
    expect(find.byType(AlarmScene), findsOneWidget);
    expect(alarm.calls, isNot(contains('stop')));

    await tester.tap(find.text('Aku telat'));
    await settle(6);
    expect(alarm.calls, contains('stop'));
    final dec = await tester.runAsync(() => repo.month(AttendanceMonth.keyOf(DateTime.now())));
    expect(dec!.late, 1);
    expect(find.text('Tutup'), findsOneWidget, reason: 'closing line before leaving');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
