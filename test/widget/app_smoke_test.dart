import 'dart:io';

import 'package:aegis_ledger/app/app.dart';
import 'package:aegis_ledger/bootstrap/providers.dart';
import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/core/time/time_zones.dart';
import 'package:aegis_ledger/features/accounts/domain/account.dart';
import 'package:aegis_ledger/features/ledger/application/ledger_service.dart';
import 'package:aegis_ledger/features/ledger/data/drift_ledger_store.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('app shell shows balances, cash flow and transactions', (tester) async {
    final db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));

    await tester.runAsync(() async {
      final svc = LedgerService(store: DriftLedgerStore(db));
      final wallet = await svc.createAccount(name: 'Dompet', type: AccountType.cash, openingBalanceMinor: 100000);
      await svc.post(TransactionDraft.simple(
        type: TransactionType.expense,
        amountMinor: 25000,
        currencyCode: 'IDR',
        accountId: wallet.id,
        categoryId: 'sys.exp.food',
        occurredAtUtc: DateTime.now().toUtc(),
        timezoneId: TimeZones.defaultZone,
        merchant: 'Warung Sri',
      ));
    });

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final packs = Directory.systemTemp.createTempSync('aegis_widget_packs_');
    addTearDown(() => packs.deleteSync(recursive: true));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        packsRootProvider.overrideWithValue(packs),
        bundledPackAssetProvider.overrideWithValue(null),
      ],
      child: const AegisApp(),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    expect(find.text('Total saldo'), findsOneWidget);
    expect(find.text('Rp75.000'), findsWidgets); // 100.000 - 25.000
    expect(find.text('Rp25.000'), findsWidgets); // expense this month

    await tester.tap(find.text('Transaksi').first);
    await settle();
    expect(find.text('Warung Sri'), findsOneWidget);
    expect(find.text('-Rp25.000'), findsOneWidget);

    await tester.tap(find.text('Rencana').first);
    await settle();
    expect(find.text('Belum ada anggaran'), findsOneWidget);
    await tester.tap(find.text('Progres'));
    await settle();
    expect(find.textContaining('Level 1'), findsWidgets);
    expect(find.text('Langkah Pertama'), findsOneWidget); // achievement card

    await tester.tap(find.byTooltip('Pengaturan'));
    await settle();
    expect(find.text('Enkripsi database'), findsOneWidget);
    expect(find.text('XP, streak & achievement'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
  });
}
