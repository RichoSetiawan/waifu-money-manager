import 'dart:io';

import 'package:aegis_ledger/app/app.dart';
import 'package:aegis_ledger/bootstrap/providers.dart';
import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/core/time/time_zones.dart';
import 'package:aegis_ledger/features/accounts/domain/account.dart';
import 'package:aegis_ledger/features/characters/data/pack_store.dart';
import 'package:aegis_ledger/features/characters/domain/character_models.dart';
import 'package:aegis_ledger/features/characters/presentation/reaction_overlay.dart';
import 'package:aegis_ledger/features/ledger/application/ledger_service.dart';
import 'package:aegis_ledger/features/ledger/data/drift_ledger_store.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:aegis_ledger/platform/audio/voice_player.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _RecordingVoice implements VoicePlayer {
  final played = <String>[];
  @override
  Future<void> play(String filePath, {required double volume, bool alarm = false}) async => played.add(filePath);
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets('posting a transaction opens the full-screen scene; it stays until tapped',
      (tester) => _flow(tester, ReactionDisplay.scene), timeout: const Timeout(Duration(seconds: 60)));
  testWidgets('card display shows a small card instead',
      (tester) => _flow(tester, ReactionDisplay.card), timeout: const Timeout(Duration(seconds: 60)));
}

Future<void> _flow(WidgetTester tester, ReactionDisplay display) async {
  {
    final db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    final packs = Directory.systemTemp.createTempSync('aegis_flow_packs_');
    addTearDown(() async {
      // Windows can still hold a just-decoded sprite open for a moment.
      for (var i = 0; i < 20; i++) {
        try {
          packs.deleteSync(recursive: true);
          return;
        } on FileSystemException {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
    });
    final voice = _RecordingVoice();

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // I/O-heavy setup happens before any widget holds a DB stream.
    late Account wallet;
    await tester.runAsync(() async {
      await PackStore(db, root: packs).ensureBundled(File('assets/packs/aegis_fanmade.zip').readAsBytesSync());
      wallet = await LedgerService(store: DriftLedgerStore(db)).createAccount(name: 'Dompet', type: AccountType.cash);
    });

    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        packsRootProvider.overrideWithValue(packs),
        bundledPackAssetProvider.overrideWithValue(null),
        voicePlayerProvider.overrideWithValue(voice),
      ],
      child: const AegisApp(),
    ));
    final container = ProviderScope.containerOf(tester.element(find.byType(HomeShell)));

    Future<void> settle([int rounds = 8]) async {
      for (var i = 0; i < rounds; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    /// Runs [op] in the test zone while alternately advancing real async
    /// work (file/DB I/O) and the fake clock. Running DB work inside
    /// `runAsync` while widgets hold stream queries in the fake zone would
    /// deadlock Drift's connection lock.
    Future<T> drive<T>(Future<T> Function() op) async {
      T? result;
      Object? error;
      var done = false;
      op().then((v) {
        result = v;
        done = true;
      }, onError: (Object e) {
        error = e;
        done = true;
      });
      for (var i = 0; i < 500 && !done; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 10));
      }
      if (error != null) throw error!;
      if (!done) fail('operation did not complete');
      return result as T;
    }

    final chars = await tester.runAsync(() => container.read(loadedCharactersProvider.future));
    expect(chars, hasLength(16));
    if (display == ReactionDisplay.card) {
      await drive(() => container.read(characterRepositoryProvider).saveSettings(const CharacterSettings(display: ReactionDisplay.card)));
      await settle(2);
    }
    final svc = container.read(ledgerServiceProvider);
    await drive(() => svc.post(TransactionDraft.simple(
          type: TransactionType.income,
          amountMinor: 1000000,
          currencyCode: 'IDR',
          accountId: wallet.id,
          categoryId: 'sys.inc.salary',
          occurredAtUtc: DateTime.now().toUtc(),
          timezoneId: TimeZones.defaultZone,
        )));
    await drive(() => container.read(outboxDispatcherProvider).drain());
    // Poll instead of a fixed number of frames: robust under CI load.
    final shown = display == ReactionDisplay.scene ? find.byType(ReactionScene) : find.byType(ReactionCard);
    for (var i = 0; i < 100 && shown.evaluate().isEmpty; i++) {
      await settle(1);
    }
    await settle(4);

    expect(shown, findsOneWidget);
    expect(find.byType(display == ReactionDisplay.scene ? ReactionCard : ReactionScene), findsNothing);
    final names = [for (final c in chars!) c.profile.displayName];
    expect(names.where((n) => find.text(n).evaluate().isNotEmpty), hasLength(1));
    expect(voice.played, hasLength(1));
    expect(voice.played.single, endsWith('.wav'));

    if (display == ReactionDisplay.scene) {
      // While the line is still typing, a tap only finishes it.
      await tester.tap(shown);
      await tester.pump(const Duration(milliseconds: 50));
      expect(shown, findsOneWidget);
      // No auto-hide: still there long after a card would have gone.
      await tester.pump(const Duration(seconds: 15));
      expect(shown, findsOneWidget);
      // The next tap closes the scene.
      await tester.tap(shown);
    } else {
      await tester.tap(find.byTooltip('Tutup'));
    }
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(shown, findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    // Animated WebP art may still be decoding a frame: let it land, then
    // run its last frame callback with nothing listening.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drive(db.close);
  }
}
