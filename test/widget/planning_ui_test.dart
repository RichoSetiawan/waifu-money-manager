import 'dart:io';

import 'package:aegis_ledger/app/app.dart';
import 'package:aegis_ledger/bootstrap/providers.dart';
import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/core/time/time_zones.dart';
import 'package:aegis_ledger/features/accounts/domain/account.dart';
import 'package:aegis_ledger/features/budgets/application/budget_service.dart';
import 'package:aegis_ledger/features/budgets/domain/budget.dart';
import 'package:aegis_ledger/features/characters/data/pack_store.dart';
import 'package:aegis_ledger/features/characters/presentation/character_gallery.dart';
import 'package:aegis_ledger/features/goals/application/goal_service.dart';
import 'package:aegis_ledger/features/goals/domain/goal.dart';
import 'package:aegis_ledger/features/ledger/application/ledger_service.dart';
import 'package:aegis_ledger/features/ledger/data/drift_ledger_store.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:aegis_ledger/platform/audio/voice_player.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Phone-sized pass over the Milestone 3 screens and the character gallery:
/// any RenderFlex overflow or build error fails the test.
void main() {
  testWidgets('planning, progress and gallery render on a phone without overflow', (tester) async {
    final db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    final packs = Directory.systemTemp.createTempSync('aegis_ui_packs_');
    addTearDown(() => packs.deleteSync(recursive: true));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.runAsync(() async {
      await PackStore(db, root: packs).ensureBundled(File('assets/packs/aegis_fanmade.zip').readAsBytesSync());
      final ledger = LedgerService(store: DriftLedgerStore(db));
      final wallet = await ledger.createAccount(name: 'Dompet', type: AccountType.cash, openingBalanceMinor: 100000);
      await ledger.post(TransactionDraft.simple(
        type: TransactionType.expense,
        amountMinor: 85000,
        currencyCode: 'IDR',
        accountId: wallet.id,
        categoryId: 'sys.exp.food',
        occurredAtUtc: DateTime.now().toUtc(),
        timezoneId: TimeZones.defaultZone,
      ));
      await BudgetService(db).create(categoryId: 'sys.exp.food', periodKind: BudgetPeriodKind.month, limitMinor: 100000);
      final goals = GoalService(db);
      final g = await goals.create(
        name: 'Dana darurat untuk keadaan yang sangat mendesak',
        targetMinor: 10000000,
        targetDateUtc: DateTime.now().toUtc().add(const Duration(days: 200)),
        autoRule: const AutoAllocationRule(percent: 10),
      );
      await goals.contribute(g.id, 2500000);
    });

    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        packsRootProvider.overrideWithValue(packs),
        bundledPackAssetProvider.overrideWithValue(null),
        voicePlayerProvider.overrideWithValue(SilentVoicePlayer()),
      ],
      child: const AegisApp(),
    ));

    Future<void> settle([int rounds = 6]) async {
      for (var i = 0; i < rounds; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    expect(find.text('Anggaran'), findsWidgets); // dashboard summary
    await tester.tap(find.text('Rencana').last);
    await settle();
    expect(find.textContaining('85%'), findsOneWidget);
    await tester.tap(find.text('Target').first);
    await settle();
    expect(find.textContaining('perlu'), findsOneWidget);
    await tester.tap(find.text('Target baru'));
    await settle();
    expect(find.text('Alokasi otomatis dari pemasukan'), findsOneWidget);
    Navigator.of(tester.element(find.text('Alokasi otomatis dari pemasukan'))).pop();
    await settle();
    await tester.tap(find.text('Progres'));
    await settle();
    expect(find.textContaining('Achievement ('), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(find.byType(HomeShell)));
    await tester.runAsync(() => container.read(loadedCharactersProvider.future));
    for (final id in ['kiana', 'andersen']) {
      unawaited(Navigator.of(tester.element(find.byType(HomeShell)))
          .push(MaterialPageRoute<void>(builder: (_) => CharacterGalleryScreen(characterKey: 'aegis.fanmade/$id'))));
      await settle();
      expect(find.text('Dialog lain'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Chibi'), 150, scrollable: find.byType(Scrollable).last);
      await settle(2);
      await tester.tap(find.text('Chibi'));
      await settle();
      await tester.scrollUntilVisible(find.text('Dialog lain'), 150, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Dialog lain'));
      await settle();
      await tester.pageBack();
      await settle();
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
  }, timeout: const Timeout(Duration(seconds: 60)));
}

void unawaited(Future<void> f) {}
