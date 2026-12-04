import 'package:aegis_ledger/features/receipts/domain/receipt_parser.dart';
import 'package:aegis_ledger/features/receipts/presentation/receipt_scan_flow.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('review sheet: pick another total, swap ambiguous date, confirm', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const scan = ReceiptScan(
      merchant: 'Warung Bu Sri',
      merchantConfidence: 0.55,
      totalMinor: 51975,
      totalConfidence: 0.9,
      totalCandidates: [TotalCandidate(51975, 11, 'GRAND TOTAL'), TotalCandidate(45000, 5, 'Subtotal')],
      taxMinor: 4725,
      date: ReceiptDate(2026, 11, 12, hour: 13, minute: 5),
      dateConfidence: 0.5,
      dateAmbiguous: true,
      ocrConfidence: 0.88,
      suggestedCategoryId: null,
      rawText: 'WARUNG BU SRI\nGRAND TOTAL 51.975',
    );

    ReceiptConfirmation? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () async => result = await showModalBottomSheet<ReceiptConfirmation>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const ReceiptReviewSheet(scan: scan),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('12 November 2026 13:05'), findsOneWidget);
    expect(find.textContaining('yakin'), findsOneWidget);
    await tester.tap(find.textContaining('Subtotal'));
    await tester.pump();
    await tester.ensureVisible(find.text('Tukar hari/bulan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tukar hari/bulan'));
    await tester.pump();
    expect(find.text('11 Desember 2026 13:05'), findsOneWidget);

    await tester.tap(find.text('Isi ke form'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.totalMinor, 45000);
    expect(result!.merchant, 'Warung Bu Sri');
    expect(result!.date, const ReceiptDate(2026, 12, 11, hour: 13, minute: 5));
  });
}
