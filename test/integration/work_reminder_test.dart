import 'dart:io';

import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/features/characters/data/pack_store.dart';
import 'package:aegis_ledger/features/characters/domain/character_models.dart';
import 'package:aegis_ledger/features/characters/domain/reaction_engine.dart';
import 'package:aegis_ledger/features/work_reminder/data/work_reminder_repository.dart';
import 'package:aegis_ledger/features/work_reminder/domain/alarm_script.dart';
import 'package:aegis_ledger/features/work_reminder/domain/work_reminder.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late Directory root;
  late List<LoadedCharacter> chars;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    root = Directory.systemTemp.createTempSync('aegis_work_');
    final store = PackStore(db, root: root);
    await store.ensureBundled(File('assets/packs/aegis_fanmade.zip').readAsBytesSync());
    chars = [for (final p in await store.loadEnabled()) ...p.pack.characters];
  });
  tearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });

  test('every character has a full escalation, a closing line and Japanese speech', () {
    expect(chars, hasLength(16));
    for (final c in chars) {
      for (final kind in WorkAlarmKind.values) {
        for (final tier in c.profile.supportedTiers) {
          final script = AlarmScript.build(
            character: c,
            tier: tier,
            kind: kind,
            risk: const AttendanceRisk(),
            occurrenceId: '2026-12-02/${kind.code}',
          );
          final where = '${c.profile.id} ${kind.code} ${tier.name}';
          expect(script, isNotNull, reason: where);
          expect(script!.stages, hasLength(6), reason: where);
          expect(script.done, isNotNull, reason: where);
          for (final s in [...script.stages.map((s) => s.reaction), script.done!]) {
            expect(s.text, isNot(contains('{')), reason: '$where: rendered');
            expect(s.composed!.speechPieces('ja'), isNotNull, reason: '$where: Japanese for ${s.line.id}');
          }
          // The anger builds up: the last stage is a critique.
          expect(script.stages.last.reaction.line.tone, Tone.critique, reason: where);
        }
      }
    }
  });

  test('a month close to an SP adds the worried note (subtitle and speech)', () {
    final rapi = chars.firstWhere((c) => c.profile.id == 'rapi');
    final script = AlarmScript.build(
      character: rapi,
      tier: AffectionTier.sibling,
      kind: WorkAlarmKind.clockIn,
      risk: const AttendanceRisk(lateSp: true, hasLate: true),
      occurrenceId: '2026-12-02/in',
    )!;
    final note = ReactionEngine.linesFor(rapi, ReactionContexts.workSpLate, AffectionTier.sibling).single;
    for (final i in [0, 2, 4]) {
      final r = script.stages[i].reaction;
      expect(r.text, endsWith(ReactionEngine.render(note.text, rapi.profile)), reason: 'stage $i');
      expect(r.composed!.speechPieces('ja')!.last, note.speech['ja']);
    }
    expect(script.stages[1].reaction.text, isNot(contains('SP')));
    // Sibling tier uses the closer lines; friendly falls back to neutral.
    final friendly = AlarmScript.build(
      character: rapi,
      tier: AffectionTier.friendly,
      kind: WorkAlarmKind.clockIn,
      risk: const AttendanceRisk(),
      occurrenceId: '2026-12-02/in',
    )!;
    expect(friendly.stages.first.reaction.line.tier, AffectionTier.neutral);
    expect(script.stages.first.reaction.line.tier, AffectionTier.sibling);
  });

  test('Dr. Maria drops "Menantu" at the romantic tier', () {
    final maria = chars.firstWhere((c) => c.profile.id == 'maria');
    String first(AffectionTier t) => AlarmScript.build(
          character: maria,
          tier: t,
          kind: WorkAlarmKind.clockIn,
          risk: const AttendanceRisk(),
          occurrenceId: 'x',
        )!
            .stages
            .map((s) => s.reaction.text)
            .join(' ');
    expect(first(AffectionTier.sibling), contains('Menantu'));
    expect(first(AffectionTier.romantic), isNot(contains('Menantu')));
  });

  test('characters take turns, or the chosen one always speaks', () {
    final seen = <String>{};
    for (var d = 0; d < 20; d++) {
      final day = DateTime(2026, 12, 1 + d);
      seen.add(AlarmScript.pickCharacter(chars, const {}, null, day, WorkAlarmKind.clockIn)!.profile.id);
    }
    expect(seen, hasLength(16), reason: 'everyone gets a turn');
    for (var d = 0; d < 10; d++) {
      final day = DateTime(2026, 12, 1 + d);
      expect(AlarmScript.pickCharacter(chars, const {}, null, day, WorkAlarmKind.clockIn),
          isNot(same(AlarmScript.pickCharacter(chars, const {}, null, day, WorkAlarmKind.clockOut))));
    }
    final rapi = chars.firstWhere((c) => c.profile.id == 'rapi');
    expect(
      AlarmScript.pickCharacter(chars, const {}, rapi.profile.key, DateTime(2026, 12, 3), WorkAlarmKind.clockOut),
      same(rapi),
    );
    // Disabled characters are skipped in rotation.
    final prefs = {
      for (final c in chars)
        c.profile.key: CharacterPreference(characterKey: c.profile.key, enabled: c == rapi, tier: AffectionTier.friendly),
    };
    expect(AlarmScript.pickCharacter(chars, prefs, null, DateTime(2026, 12, 9), WorkAlarmKind.clockIn), same(rapi));
  });

  test('settings and monthly attendance are stored; old months are pruned', () async {
    final repo = WorkReminderRepository(db);
    expect((await repo.settings()).enabled, isFalse);
    await repo.saveSettings(const WorkReminderSettings(enabled: true, stageSeconds: 15));
    expect((await repo.settings()).stageSeconds, 15);

    await repo.addLate(DateTime(2026, 12, 2));
    await repo.addLate(DateTime(2026, 12, 3));
    await repo.addAbsent(DateTime(2026, 12, 4));
    final dec = await repo.month('2026-12');
    expect((dec.late, dec.absent), (2, 1));
    expect((await repo.month('2026-11')).late, 0, reason: 'each month starts fresh');

    for (var i = 0; i < 30; i++) {
      final d = DateTime(2024, 1 + i, 1);
      await repo.saveMonth(AttendanceMonth(month: AttendanceMonth.keyOf(d), late: 1));
    }
    expect((await repo.month('2024-01')).late, 0, reason: 'older than 24 months');
    expect((await repo.month(AttendanceMonth.keyOf(DateTime(2024, 30, 1)))).late, 1);
  });
}
