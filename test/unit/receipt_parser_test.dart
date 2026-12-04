import 'package:aegis_ledger/features/receipts/domain/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

List<OcrLine> lines(String text, {double? conf}) {
  final out = <OcrLine>[];
  var y = 0.0;
  for (final l in text.split('\n')) {
    out.add(OcrLine(l, confidence: conf, top: y));
    y += 10;
  }
  return out;
}

final now = DateTime.utc(2026, 11, 30, 5);

void main() {
  group('amount tokens', () {
    test('Indonesian and international notation → whole rupiah', () {
      expect(ReceiptParser.parseAmount('25.000'), 25000);
      expect(ReceiptParser.parseAmount('1.250.000'), 1250000);
      expect(ReceiptParser.parseAmount('25.000,00'), 25000);
      expect(ReceiptParser.parseAmount('25,000.00'), 25000);
      expect(ReceiptParser.parseAmount('25000'), 25000);
      expect(ReceiptParser.parseAmount('Rp 15.500'), 15500);
      expect(ReceiptParser.parseAmount('8992761111111'), isNull); // barcode
      expect(ReceiptParser.parseAmount('abc'), isNull);
      expect(ReceiptParser.parseAmount('0'), isNull);
    });
  });

  test('minimarket receipt: brand, total over subtotal/cash/change, date with time', () {
    final r = ReceiptParser.parse(lines('''
INDOMARET
PT INDOMARCO PRIMA
JL. MERDEKA NO. 10 BANDUNG
NPWP 01.337.994.6-092.000
29.11.2026-19:42 2.0.31 ABC/1/NINA
AQUA 600ML       2   3.500   7.000
INDOMIE GORENG   3   3.100   9.300
SUB TOTAL                    16.300
HEMAT                        -1.000
TOTAL BELANJA :              15.300
TUNAI                        20.000
KEMBALIAN                     4.700
PPN : 1.516
TERIMA KASIH'''), nowUtc: now);
    expect(r.merchant, 'Indomaret');
    expect(r.suggestedCategoryId, 'sys.exp.groceries');
    expect(r.totalMinor, 15300);
    expect(r.totalConfidence, greaterThan(0.7));
    expect(r.date, const ReceiptDate(2026, 11, 29, hour: 19, minute: 42));
    expect(r.dateAmbiguous, isFalse);
    expect(r.taxMinor, 1516);
    expect(r.totalCandidates.map((c) => c.amountMinor), contains(16300)); // subtotal offered as alternative
  });

  test('restaurant: grand total = subtotal + tax + service, unknown merchant from header', () {
    final r = ReceiptParser.parse(lines('''
WARUNG MAKAN BU SRI
Jl. Kaliurang Km 5
Telp 0274-555123
Tgl: 12/11/2026  13:05
Nasi Goreng Spesial      35.000
Es Teh Manis x2          10.000
Subtotal                 45.000
Service 5%                2.250
PB1 10%                   4.725
GRAND TOTAL              51.975
DEBIT BCA                51.975'''), nowUtc: now);
    expect(r.merchant, 'Warung Makan Bu Sri');
    expect(r.merchantConfidence, greaterThan(0.4));
    expect(r.totalMinor, 51975);
    expect(r.taxMinor, 4725);
    expect(r.date, const ReceiptDate(2026, 11, 12, hour: 13, minute: 5));
    expect(r.dateAmbiguous, isTrue, reason: '12/11 could be 11 December');
  });

  test('total on the next line, text month, OCR digit confusion', () {
    final r = ReceiptParser.parse(lines('''
KOPI KENANGAN
Grand Indonesia
05 Nov 2026 08:15
Kopi Kenangan Mantan     18.OOO
TOTAL
Rp 18.OOO'''), nowUtc: now);
    expect(r.merchant, 'Kopi Kenangan');
    expect(r.suggestedCategoryId, 'sys.exp.food');
    expect(r.totalMinor, 18000);
    expect(r.date, const ReceiptDate(2026, 11, 5, hour: 8, minute: 15));
    expect(r.dateAmbiguous, isFalse);
  });

  test('item counts, discounts and change are never the total', () {
    final r = ReceiptParser.parse(lines('''
TOKO SERBA ADA
TOTAL ITEM 12
DISKON 50.000
TOTAL 120.000
CASH 200.000
KEMBALI 80.000'''), nowUtc: now);
    expect(r.totalMinor, 120000);
    expect(r.totalCandidates.map((c) => c.amountMinor), isNot(contains(12)));
    expect(r.totalCandidates.map((c) => c.amountMinor), isNot(contains(50000)));
    expect(r.totalCandidates.map((c) => c.amountMinor), isNot(contains(80000)));
  });

  test('cash minus change recovers a total the OCR missed', () {
    final r = ReceiptParser.parse(lines('''
TOKO ABC
Barang 1     30.000
Barang 2     12.500
TUNAI        50.000
KEMBALI       7.500'''), nowUtc: now);
    expect(r.totalMinor, 42500);
  });

  test('ISO dates, foreign mm/dd, and implausible dates', () {
    expect(ReceiptParser.parse(lines('X\n2026-10-03 10:00'), nowUtc: now).date, const ReceiptDate(2026, 10, 3, hour: 10, minute: 0));
    final us = ReceiptParser.parse(lines('X\n11/25/26'), nowUtc: now);
    expect(us.date, const ReceiptDate(2026, 11, 25));
    expect(us.dateAmbiguous, isFalse);
    expect(ReceiptParser.parse(lines('X\n31/02/2026'), nowUtc: now).date, isNull);
    final future = ReceiptParser.parse(lines('X\n01/12/2027'), nowUtc: now);
    expect(future.dateConfidence, lessThan(0.4));
  });

  test('no keywords: falls back to the largest amount with low confidence', () {
    final r = ReceiptParser.parse(lines('''
PEDAGANG KAKI LIMA
Bakso 15.000
Es jeruk 5.000
20.000'''), nowUtc: now);
    expect(r.totalMinor, 20000);
    expect(r.totalConfidence, lessThan(0.4));
  });

  test('OCR confidence scales field confidence; empty input is empty', () {
    const text = 'TOKO A\nTOTAL 10.000';
    final hi = ReceiptParser.parse(lines(text, conf: 0.95), nowUtc: now);
    final lo = ReceiptParser.parse(lines(text, conf: 0.2), nowUtc: now);
    expect(hi.totalConfidence, greaterThan(lo.totalConfidence));
    expect(ReceiptParser.parse(const [], nowUtc: now).isEmpty, isTrue);
  });

  test('lines are ordered by position, not by engine output order', () {
    final r = ReceiptParser.parse(const [
      OcrLine('TOTAL 9.000', top: 90),
      OcrLine('ALFAMART', top: 0),
      OcrLine('KEMBALI 1.000', top: 110),
      OcrLine('TUNAI 10.000', top: 100),
    ], nowUtc: now);
    expect(r.merchant, 'Alfamart');
    expect(r.totalMinor, 9000);
    expect(r.rawText.split('\n').first, 'ALFAMART');
  });
}
