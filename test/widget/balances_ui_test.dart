import 'dart:io';

import 'package:aegis_ledger/app/app.dart';
import 'package:aegis_ledger/app/formatting.dart';
import 'package:aegis_ledger/bootstrap/providers.dart';
import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/features/accounts/domain/account.dart';
import 'package:aegis_ledger/features/ledger/application/ledger_service.dart';
import 'package:aegis_ledger/features/ledger/data/drift_ledger_store.dart';
import 'package:aegis_ledger/features/settings/data/settings_repository.dart';
import 'package:aegis_ledger/platform/audio/voice_player.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late Directory packs;

  Future<void> start(WidgetTester tester, {Size size = const Size(390, 844)}) async {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    packs = Directory.systemTemp.createTempSync('aegis_balances_');
    addTearDown(() => packs.deleteSync(recursive: true));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await LedgerService(store: DriftLedgerStore(db))
          .createAccount(name: 'Dompet', type: AccountType.cash, openingBalanceMinor: 1234567);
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
    await settle(tester);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
  }

  testWidgets('the eye hides balances everywhere and stays hidden', (tester) async {
    await start(tester);
    final amount = formatMoney(1234567);
    expect(find.text(amount), findsWidgets);
    expect(find.text('Rp ••••••'), findsNothing);

    await tester.tap(find.byTooltip('Sembunyikan saldo'));
    await settle(tester);
    expect(find.text(amount), findsNothing);
    expect(find.text('Rp ••••••'), findsWidgets);
    final stored = await tester.runAsync(() => SettingsRepository(db).readRaw(SettingsRepository.keyHideBalances));
    expect(stored, 'on');

    // Other tabs follow, and offer the same toggle in the app bar.
    await tester.tap(find.text('Akun').last);
    await settle(tester);
    expect(find.text(amount), findsNothing);
    expect(find.text('Rp ••••••'), findsOneWidget);
    await tester.tap(find.byTooltip('Tampilkan saldo'));
    await settle(tester);
    expect(find.text(amount), findsOneWidget);

    await finish(tester);
  });

  testWidgets('new account: with the keyboard open the buttons never cover the opening balance', (tester) async {
    await start(tester, size: const Size(360, 640));
    await tester.tap(find.text('Akun').last);
    await settle(tester);
    await tester.tap(find.text('Akun baru'));
    await settle(tester);
    // Keyboard up: the dialog only has the space above it.
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await settle(tester);

    final field = find.widgetWithText(TextField, 'Saldo awal');
    await tester.ensureVisible(field);
    await settle(tester);
    final fieldRect = tester.getRect(field);
    for (final label in ['Batal', 'Simpan']) {
      expect(fieldRect.overlaps(tester.getRect(find.text(label))), isFalse, reason: label);
    }
    expect(fieldRect.bottom, lessThanOrEqualTo(640 - 320));
    await tester.enterText(field, '50000');
    await tester.enterText(find.widgetWithText(TextField, 'Nama (mis. Dompet, BCA, GoPay)'), 'Bank');
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    expect(find.text('Saldo awal'), findsNothing, reason: 'dialog closed after saving');

    await finish(tester);
  });
}

Future<void> settle(WidgetTester tester, [int rounds = 6]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
