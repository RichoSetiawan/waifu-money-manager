import 'dart:convert';
import 'dart:io';

import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/core/errors/failures.dart';
import 'package:aegis_ledger/core/events/domain_event.dart';
import 'package:aegis_ledger/features/characters/application/character_reaction_consumer.dart';
import 'package:aegis_ledger/features/characters/data/character_repository.dart';
import 'package:aegis_ledger/features/characters/data/pack_store.dart';
import 'package:aegis_ledger/features/characters/domain/character_models.dart';
import 'package:aegis_ledger/features/characters/domain/reaction_engine.dart';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

final fanZip = File('assets/packs/aegis_fanmade.zip').readAsBytesSync();
const mainContexts = [
  'expense', 'expense_impulsive', 'income', 'transfer', 'budget_warning', 'goal_completed',
  // Milestone 3
  'budget_exceeded', 'streak', 'achievement', 'level_up',
];

void main() {
  late AppDatabase db;
  late Directory root;
  late PackStore store;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    root = Directory.systemTemp.createTempSync('aegis_packs_');
    store = PackStore(db, root: root);
  });
  tearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });

  Future<List<LoadedCharacter>> installFan() async {
    await store.ensureBundled(fanZip);
    return [for (final p in await store.loadEnabled()) ...p.pack.characters];
  }

  group('bundled fan pack', () {
    test('installs and loads all 16 characters with complete assets', () async {
      final chars = await installFan();
      expect(chars.map((c) => c.profile.id).toSet(), {
        'yuuka', 'hoshino', 'wakamo', 'kazusa', 'mika', 'saori', 'rapi', 'anis', 'andersen', 'marian', //
        'maria', 'topaz', 'firefly', 'kiana', 'bronya', 'elysia',
      });
      // Blue Archive, NIKKE, Honkai: Star Rail, Honkai Impact 3rd.
      expect(chars.map((c) => c.profile.franchise).toSet().length, 4);
      for (final c in chars) {
        expect(c.expressionFiles.keys.toSet(), Expressions.all.toSet(), reason: c.profile.id);
        expect(c.spriteFiles.keys.toSet(), Expressions.all.toSet(), reason: '${c.profile.id} sprites');
        for (final t in Tone.values) {
          expect(c.voiceClips[t], isNotEmpty, reason: '${c.profile.id} voice $t');
        }
        for (final ctx in mainContexts) {
          for (final tier in c.profile.supportedTiers) {
            final lines = ReactionEngine.linesFor(c, ctx, tier);
            expect(lines, isNotEmpty, reason: '${c.profile.id} $ctx $tier');
            // Authored for this exact context and tier (no silent fallback).
            expect(lines.first.context, ctx, reason: '${c.profile.id} $ctx $tier');
            expect(lines.first.tier, tier, reason: '${c.profile.id} $ctx $tier');
          }
        }
      }
    });

    test('canon minors never get romantic content; adult Kiana (Part 2) does', () async {
      final chars = await installFan();
      const adults = ['rapi', 'anis', 'andersen', 'marian', 'maria', 'topaz', 'firefly', 'kiana', 'bronya', 'elysia'];
      for (final id in adults) {
        final adult = chars.firstWhere((c) => c.profile.id == id);
        expect(adult.profile.supportedTiers, contains(AffectionTier.romantic), reason: id);
        // Partner versions of every alarm stage and the closing lines.
        for (final kind in ['in', 'out']) {
          for (final ctx in [for (var i = 0; i < 6; i++) ReactionContexts.workStage(kind, i), ReactionContexts.workDone(kind)]) {
            final lines = ReactionEngine.linesFor(adult, ctx, AffectionTier.romantic);
            expect(lines.every((l) => l.tier == AffectionTier.romantic), isTrue, reason: '$id $ctx');
          }
        }
        expect(ReactionEngine.linesFor(adult, 'greeting', AffectionTier.romantic).first.tier, AffectionTier.romantic, reason: id);
      }
      // Blue Archive students.
      for (final id in ['yuuka', 'hoshino', 'wakamo', 'kazusa', 'mika', 'saori']) {
        final c = chars.firstWhere((c) => c.profile.id == id);
        expect(c.fragments.where((f) => f.tier == AffectionTier.romantic), isEmpty, reason: id);
        expect(c.profile.supportedTiers, isNot(contains(AffectionTier.romantic)), reason: id);
        expect(c.lines.where((l) => l.tier == AffectionTier.romantic), isEmpty, reason: id);
        expect(c.profile.clampTier(AffectionTier.romantic), AffectionTier.sibling);
      }
    });

    test('every character has a fixed Supertonic voice; only Maria and Marian share one', () async {
      final chars = await installFan();
      const hz = [193.0, 215.0, 168.0, 199.0, 168.0, 142.0, 97.0, 111.0, 124.0, 88.0];
      final voices = <String, String>{};
      for (final c in chars) {
        final v = c.profile.voice.supertonic;
        expect(v, isNotNull, reason: c.profile.id);
        final female = c.profile.gender == CharacterGender.female;
        expect(v!.sid < 5, female, reason: '${c.profile.id}: speaker of matching gender');
        // No female voice deeper than Topaz's (Hoshino's sleepy voice excepted).
        if (female && c.profile.id != 'hoshino') {
          expect(hz[v.sid] * v.pitch, greaterThanOrEqualTo(192.5), reason: c.profile.id);
        }
        voices[c.profile.id] = '${v.sid}/${v.pitch}';
      }
      expect(voices['maria'], voices['marian']);
      expect(voices['andersen'], '9/1.0');
      expect({...voices.values}, hasLength(voices.length - 1));
    });

    test('every line has a Japanese spoken version and a Japanese address', () async {
      for (final c in await installFan()) {
        expect(c.profile.addressSpeech['ja'], isNotNull, reason: c.profile.id);
        for (final l in c.lines) {
          final ja = l.speech['ja'];
          expect(ja, isNotNull, reason: '${c.profile.id}/${l.id}');
          expect(ja, isNot(matches(RegExp(r'\d'))), reason: '${c.profile.id}/${l.id}');
          expect(RegExp('[\u3040-\u30ff\u4e00-\u9fff]').hasMatch(ja!), isTrue, reason: 'Japanese script: ${c.profile.id}/${l.id}');
        }
        expect(c.fragments.where((f) => f.speech['ja'] != null).length, greaterThanOrEqualTo(12), reason: c.profile.id);
      }
    });

    test('dialogue never contains amounts or unknown placeholders', () async {
      for (final c in await installFan()) {
        expect(c.fragments.length, greaterThanOrEqualTo(12), reason: '${c.profile.id} fragments');
        for (final f in c.fragments) {
          expect(f.text, isNot(matches(RegExp(r'\d'))), reason: '${c.profile.id}/${f.id}');
          expect(f.text.replaceAll('{address}', ''), isNot(contains('{')), reason: '${c.profile.id}/${f.id}');
        }
        for (final l in c.lines) {
          expect(l.text, isNot(matches(RegExp(r'\d'))), reason: '${c.profile.id}/${l.id}');
          expect(l.text.replaceAll('{address}', ''), isNot(contains('{')), reason: '${c.profile.id}/${l.id}');
        }
      }
    });

    test('voice clips are valid PCM WAV files', () async {
      final packs = await (() async {
        await store.ensureBundled(fanZip);
        return store.loadEnabled();
      })();
      final pack = packs.single;
      final clip = pack.pack.characters.first.voiceClips[Tone.praise]!.first;
      final bytes = File(pack.reader.resolve(clip)).readAsBytesSync();
      expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF');
      expect(ascii.decode(bytes.sublist(8, 12)), 'WAVE');
      expect(bytes.length, greaterThan(44 + 16000 * 2 ~/ 10)); // > 0.1 s
    });

    test('concurrent installs are serialised (slow devices re-request the bundled pack)', () async {
      final results = await Future.wait([
        store.ensureBundled(fanZip),
        store.ensureBundled(fanZip),
        store.loadEnabled(),
        store.ensureBundled(fanZip),
      ]);
      expect(results, hasLength(4));
      expect(await db.select(db.installedPacks).get(), hasLength(1));
      expect(root.listSync().map((e) => p.basename(e.path)).where((n) => n.startsWith('.')), isEmpty,
          reason: 'no staging/backup leftovers');
      final errors = <String>[];
      final loaded = await store.loadEnabled(onError: (id, e) => errors.add(id));
      expect(errors, isEmpty);
      expect(loaded.single.pack.characters, hasLength(16));
    });

    test('ensureBundled is idempotent and keeps the user\'s enabled flag', () async {
      await store.ensureBundled(fanZip);
      await store.setEnabled('aegis.fanmade', false);
      await store.ensureBundled(fanZip);
      final rows = await db.select(db.installedPacks).get();
      expect(rows.single.enabled, isFalse);
      expect(await store.loadEnabled(), isEmpty);
    });
  });

  group('pack installer security (TDD §8.3)', () {
    Map<String, List<int>> fanFiles() {
      final a = ZipDecoder().decodeBytes(fanZip);
      return {for (final f in a.files.where((f) => f.isFile)) f.name: f.readBytes()!};
    }

    List<int> zip(Map<String, List<int>> files) {
      final a = Archive();
      files.forEach((k, v) => a.addFile(ArchiveFile.bytes(k, v)));
      return ZipEncoder().encodeBytes(a);
    }

    Map<String, Object?> manifestOf(Map<String, List<int>> files) =>
        (jsonDecode(utf8.decode(files['manifest.json']!)) as Map).cast<String, Object?>();

    List<int> withManifest(Map<String, List<int>> files, Map<String, Object?> m) =>
        zip({...files, 'manifest.json': utf8.encode(jsonEncode(m))});

    Future<void> rejects(List<int> bytes, Matcher message) async {
      await expectLater(store.install(bytes), throwsA(isA<PackFailure>().having((f) => f.message, 'msg', message)));
      expect(root.listSync().where((e) => p.basename(e.path).startsWith('.staging')), isEmpty,
          reason: 'staging must be cleaned up');
    }

    /// [files] with [path] replaced by [bytes] and the manifest hash updated.
    List<int> withFile(Map<String, List<int>> files, String path, List<int> bytes) {
      final m = manifestOf(files);
      final assets = [
        for (final e in (m['assets'] as List).cast<Map>())
          if (e['path'] != path) e,
        {'path': path, 'sha256': sha256.convert(bytes).toString()},
      ];
      return withManifest({...files, path: bytes}, {...m, 'assets': assets});
    }

    test('art.json: one stored image serves several expressions and both art styles', () async {
      final chars = await installFan();
      final anis = chars.firstWhere((c) => c.profile.id == 'anis');
      expect(anis.spriteFiles.keys.toSet(), Expressions.all.toSet());
      expect(anis.spriteFiles.values.toSet(), {'characters/anis/sprites/neutral.webp'});
      expect(anis.expressionFiles.values.toSet(), {'characters/anis/sprites/neutral.webp'});
      final files = fanFiles();
      expect(files.keys.where((k) => k.startsWith('characters/anis/') && k.endsWith('.webp')), hasLength(1),
          reason: 'identical art is stored once');
    });

    test('art.json aliases to missing, non-image or outside files are rejected', () async {
      final files = fanFiles();
      const art = 'characters/anis/art.json';
      List<int> alias(String target) => utf8.encode(jsonEncode({'alias': {'sprites/happy': target}}));
      await rejects(withFile(files, art, alias('sprites/missing.webp')), contains('target alias'));
      await rejects(withFile(files, art, alias('profile.json')), contains('target alias'));
      await rejects(withFile(files, art, alias('../yuuka/sprites/neutral.webp')), contains('Path tidak aman'));
    });

    test('zip-slip path is rejected', () async {
      final files = fanFiles();
      final m = manifestOf(files);
      final evil = utf8.encode('{}');
      (m['assets'] as List).add({'path': '../evil.json', 'sha256': sha256.convert(evil).toString()});
      await rejects(withManifest({...files, '../evil.json': evil}, m), contains('Path tidak aman'));
      expect(File(p.join(root.parent.path, 'evil.json')).existsSync(), isFalse);
    });

    test('hash mismatch, unlisted and missing files are rejected', () async {
      final files = fanFiles();
      final tampered = {...files};
      final key = files.keys.firstWhere((k) => k.endsWith('/profile.json'));
      tampered[key] = utf8.encode('<svg/>');
      await rejects(zip(tampered), contains('Hash tidak cocok'));

      await rejects(zip({...files, 'characters/yuuka/extra.png': [1, 2, 3]}), contains('tidak terdaftar'));

      final missing = {...files}..remove(key);
      await rejects(zip(missing), contains('Asset hilang'));
    });

    test('disallowed file types and non-zip files are rejected', () async {
      final files = fanFiles();
      final m = manifestOf(files);
      final exe = [0x4d, 0x5a];
      (m['assets'] as List).add({'path': 'tool.exe', 'sha256': sha256.convert(exe).toString()});
      await rejects(withManifest({...files, 'tool.exe': exe}, m), contains('tidak diizinkan'));
      await rejects(utf8.encode('not a zip at all'), contains('zip'));
    });

    test('a malformed update never damages the installed pack', () async {
      await store.ensureBundled(fanZip);
      final files = fanFiles();
      final profileKey = 'characters/yuuka/profile.json';
      final badProfile = utf8.encode(jsonEncode({'id': 'yuuka', 'display_name': 'x', 'franchise': 'x', 'gender': 'robot', 'affection_tiers': ['neutral']}));
      final m = manifestOf(files);
      final installedVersion = m['pack_version'] as int;
      m['pack_version'] = installedVersion + 1;
      for (final a in (m['assets'] as List).cast<Map>()) {
        if (a['path'] == profileKey) a['sha256'] = sha256.convert(badProfile).toString();
      }
      await rejects(withManifest({...files, profileKey: badProfile}, m), contains('gender'));
      final loaded = await store.loadEnabled();
      expect(loaded.single.row.version, installedVersion);
      expect(loaded.single.pack.characters.length, 16);
    });

    test('uninstall removes files and preferences but nothing financial', () async {
      final repo = CharacterRepository(db);
      await store.install(fanZip, source: 'imported');
      await repo.savePreference(const CharacterPreference(characterKey: 'aegis.fanmade/rapi', enabled: false, tier: AffectionTier.romantic));
      await store.uninstall('aegis.fanmade');
      expect(Directory(p.join(root.path, 'aegis.fanmade')).existsSync(), isFalse);
      expect(await repo.preferences(), isEmpty);
      expect((await db.select(db.categories).get()), isNotEmpty);
    });
  });

  group('ReactionEngine', () {
    late List<LoadedCharacter> chars;
    setUp(() async => chars = await installFan());

    Reaction? resolve(String id, {String ctx = 'income', Map<String, CharacterPreference> prefs = const {}, CharacterSettings s = const CharacterSettings(), DateTime? last}) =>
        ReactionEngine.resolve(
          eventId: id,
          context: ctx,
          characters: chars,
          preferences: prefs,
          settings: s,
          nowUtc: DateTime.utc(2026, 11, 29, 12),
          lastReactionAtUtc: last,
        );

    test('is deterministic per event id and spreads across characters', () {
      final picks = <String>{};
      for (var i = 0; i < 200; i++) {
        final a = resolve('evt-$i')!;
        final b = resolve('evt-$i')!;
        expect(a.character.profile.key, b.character.profile.key);
        expect(a.line.id, b.line.id);
        picks.add(a.character.profile.id);
      }
      expect(picks.length, greaterThanOrEqualTo(8));
    });

    test('impulsive tag maps to critique lines', () {
      final e = DomainEvent(id: 'x', type: EventTypes.expensePosted, payload: const {'tags': ['impulsive']}, createdAtUtc: DateTime.utc(2026));
      expect(ReactionEngine.contextFor(e), ReactionContexts.expenseImpulsive);
      expect(resolve('x', ctx: ReactionContexts.expenseImpulsive)!.line.tone, Tone.critique);
    });

    test('gender filter, disabled characters and address rendering', () {
      final male = resolve('m', s: const CharacterSettings(genderFilter: GenderFilter.male))!;
      expect(male.character.profile.gender, CharacterGender.male);
      final onlyRapi = {
        for (final c in chars)
          c.profile.key: CharacterPreference(characterKey: c.profile.key, enabled: c.profile.id == 'rapi', tier: AffectionTier.romantic),
      };
      final r = resolve('r', prefs: onlyRapi)!;
      expect(r.character.profile.id, 'rapi');
      expect(r.line.tier, AffectionTier.romantic);
      expect(r.text, isNot(contains('{address}')));
    });

    test('cooldown, frequency and master switch suppress reactions', () {
      final now = DateTime.utc(2026, 11, 29, 12);
      expect(resolve('c', last: now.subtract(const Duration(seconds: 5))), isNull);
      expect(resolve('c', last: now.subtract(const Duration(seconds: 30))), isNotNull);
      expect(resolve('c', s: const CharacterSettings(enabled: false)), isNull);
      var shown = 0;
      for (var i = 0; i < 1000; i++) {
        if (resolve('f$i', s: const CharacterSettings(frequency: ReactionFrequency.rarely)) != null) shown++;
      }
      expect(shown, inInclusiveRange(120, 280)); // ~20%
    });
  });

  group('CharacterReactionConsumer', () {
    test('is idempotent per event and skips stale replays', () async {
      final chars = await installFan();
      final bus = ReactionBus();
      final got = <Reaction>[];
      bus.stream.listen(got.add);
      final now = DateTime.utc(2026, 11, 29, 12);
      final consumer = CharacterReactionConsumer(
        repository: CharacterRepository(db),
        characters: () async => chars,
        bus: bus,
        clock: () => now,
      );
      final fresh = DomainEvent(id: 'e1', type: EventTypes.incomePosted, payload: const {}, createdAtUtc: now);
      await consumer.handle(fresh);
      await consumer.handle(fresh);
      final stale = DomainEvent(
          id: 'e2', type: EventTypes.expensePosted, payload: const {}, createdAtUtc: now.subtract(const Duration(hours: 2)));
      await CharacterReactionConsumer(
        repository: CharacterRepository(db),
        characters: () async => chars,
        bus: bus,
        clock: () => now.add(const Duration(minutes: 1)),
      ).handle(stale);
      await Future<void>.delayed(Duration.zero);
      expect(got.length, 1);
      expect((await db.select(db.characterReactions).get()).length, 2);
      await bus.dispose();
    });
  });

  test('migration v1 → v2 keeps ledger data and adds character tables', () async {
    final raw = sqlite3.openInMemory();
    raw.execute(File('test/fixtures/schema_v1.sql').readAsStringSync());
    raw.execute("INSERT INTO accounts (id, name, type, currency_code, opening_balance_minor, created_at) "
        "VALUES ('a1', 'Dompet', 'cash', 'IDR', 5000, 0)");
    raw.execute('PRAGMA user_version = 1');
    final migrated = AppDatabase(DatabaseConnection(NativeDatabase.opened(raw)));
    addTearDown(migrated.close);
    expect((await migrated.select(migrated.accounts).getSingle()).openingBalanceMinor, 5000);
    expect(await migrated.select(migrated.installedPacks).get(), isEmpty);
    expect(await migrated.select(migrated.characterPreferences).get(), isEmpty);
    final v = await migrated.customSelect('PRAGMA user_version').getSingle();
    expect(v.data.values.first, migrated.schemaVersion);
  });
}
