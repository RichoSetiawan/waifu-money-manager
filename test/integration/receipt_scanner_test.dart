import 'dart:io';
import 'dart:typed_data';

import 'package:aegis_ledger/features/receipts/application/receipt_scanner.dart';
import 'package:aegis_ledger/features/receipts/data/ocr_engines.dart';
import 'package:aegis_ledger/features/receipts/domain/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// Engine stub: records what it saw and returns fixed text (or throws).
class _FakeEngine implements OcrEngine {
  _FakeEngine({this.fail = false});
  final bool fail;
  final seenFiles = <String>[];
  final seenDirs = <String>[];

  @override
  String get name => 'fake';

  @override
  Future<List<OcrLine>> recognize(File image, {required Directory workDir}) async {
    seenFiles.add(image.path);
    seenDirs.add(workDir.path);
    expect(image.existsSync(), isTrue, reason: 'temp copy exists during OCR');
    expect(p.isWithin(workDir.path, image.path), isTrue);
    File(p.join(workDir.path, 'derived.png')).writeAsBytesSync([1, 2, 3]); // derived artifact
    if (fail) throw const OcrUnavailable('boom');
    return const [OcrLine('ALFAMART', top: 0), OcrLine('TOTAL 12.500', top: 10)];
  }
}

void main() {
  late Directory cache;
  late ReceiptTempStore temp;

  setUp(() {
    cache = Directory.systemTemp.createTempSync('aegis_cache_');
    temp = ReceiptTempStore(() async => cache);
  });
  tearDown(() {
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });

  Directory tmpRoot() => Directory(p.join(cache.path, ReceiptTempStore.folder));
  bool tmpEmpty() => !tmpRoot().existsSync() || tmpRoot().listSync().isEmpty;

  test('zero retention: temp copy and derived files are deleted after a successful scan', () async {
    final engine = _FakeEngine();
    final scan = await ReceiptScanner(engine: engine, temp: temp).scanBytes(Uint8List.fromList([9, 9, 9]), fileName: 'IMG.JPG');
    expect(scan.totalMinor, 12500);
    expect(scan.merchant, 'Alfamart');
    expect(p.basename(engine.seenFiles.single), 'input.jpg');
    expect(File(engine.seenFiles.single).existsSync(), isFalse);
    expect(Directory(engine.seenDirs.single).existsSync(), isFalse);
    expect(tmpEmpty(), isTrue);
  });

  test('zero retention also on failure', () async {
    final engine = _FakeEngine(fail: true);
    await expectLater(ReceiptScanner(engine: engine, temp: temp).scanBytes(Uint8List.fromList([1])), throwsA(isA<OcrUnavailable>()));
    expect(Directory(engine.seenDirs.single).existsSync(), isFalse);
    expect(tmpEmpty(), isTrue);
  });

  test('input validation: empty, oversized, unknown extensions', () async {
    final s = ReceiptScanner(engine: _FakeEngine(), temp: temp);
    await expectLater(s.scanBytes(Uint8List(0)), throwsA(isA<OcrUnavailable>()));
    await expectLater(s.scanBytes(Uint8List(ReceiptScanner.maxBytes + 1)), throwsA(isA<OcrUnavailable>()));
    final engine = _FakeEngine();
    await ReceiptScanner(engine: engine, temp: temp).scanBytes(Uint8List.fromList([1]), fileName: '../../evil.exe');
    expect(p.basename(engine.seenFiles.single), 'input.jpg', reason: 'file name never reaches the file system');
  });

  test('image dimension bombs are rejected from the header, before decoding', () async {
    // A valid PNG header declaring 20000×20000 pixels (400 MP) in a few bytes.
    final png = img.encodePng(img.Image(width: 1, height: 1));
    final bytes = Uint8List.fromList(png);
    final view = ByteData.sublistView(bytes);
    view.setUint32(16, 20000); // IHDR width
    view.setUint32(20, 20000); // IHDR height
    final engine = _FakeEngine();
    await expectLater(ReceiptScanner(engine: engine, temp: temp).scanBytes(bytes, fileName: 'x.png'),
        throwsA(isA<OcrUnavailable>().having((e) => e.message, 'message', contains('esolusi'))));
    // Just above our own 50 MP limit (below the image library's) too.
    view.setUint32(16, 8000);
    view.setUint32(20, 8000);
    await expectLater(ReceiptScanner(engine: engine, temp: temp).scanBytes(bytes, fileName: 'x.png'),
        throwsA(isA<OcrUnavailable>()));
    expect(engine.seenFiles, isEmpty);
    expect(engine.seenFiles, isEmpty);
  });

  test('startup cleanup removes crash leftovers; user originals are never deleted', () async {
    final leftover = Directory(p.join(tmpRoot().path, 'crashed-session'))..createSync(recursive: true);
    File(p.join(leftover.path, 'input.jpg')).writeAsBytesSync([1]);
    expect(await temp.cleanupStale(), 1);
    expect(tmpEmpty(), isTrue);

    final outside = Directory.systemTemp.createTempSync('aegis_user_');
    addTearDown(() => outside.deleteSync(recursive: true));
    final original = File(p.join(outside.path, 'struk.jpg'))..writeAsBytesSync([1]);
    expect(await temp.deleteIfAppOwned(original.path), isFalse);
    expect(original.existsSync(), isTrue);
    // ".." tricks cannot escape the cache root either.
    expect(await temp.deleteIfAppOwned(p.join(cache.path, '..', p.basename(outside.path), 'struk.jpg')), isFalse);
    expect(original.existsSync(), isTrue);

    final pickerCopy = File(p.join(cache.path, 'image_picker', 'x.jpg'))..createSync(recursive: true);
    expect(await temp.deleteIfAppOwned(pickerCopy.path), isTrue);
    expect(pickerCopy.existsSync(), isFalse);
  });

  test('preprocessing: downsizes, grayscales, writes inside the work dir', () async {
    final work = Directory(p.join(cache.path, 'w'))..createSync();
    final big = img.Image(width: 3000, height: 1000);
    img.fill(big, color: img.ColorRgb8(200, 40, 40));
    final src = File(p.join(cache.path, 'src.jpg'))..writeAsBytesSync(img.encodeJpg(big));
    final out = await prepareForOcr(src, work);
    expect(p.isWithin(work.path, out.path), isTrue);
    final decoded = img.decodePng(out.readAsBytesSync())!;
    expect(decoded.width, 2400);
    final px = decoded.getPixel(10, 10);
    expect(px.r, px.g);

    final notAnImage = File(p.join(cache.path, 'x.jpg'))..writeAsBytesSync([1, 2, 3]);
    expect((await prepareForOcr(notAnImage, work)).path, notAnImage.path);
  });

  test('Tesseract TSV is grouped into lines with confidence', () {
    const tsv = 'level\tpage_num\tblock_num\tpar_num\tline_num\tword_num\tleft\ttop\twidth\theight\tconf\ttext\n'
        '1\t1\t0\t0\t0\t0\t0\t0\t800\t1200\t-1\t\n'
        '5\t1\t1\t1\t1\t1\t20\t10\t100\t20\t96.5\tINDOMARET\n'
        '5\t1\t1\t1\t2\t1\t20\t300\t80\t20\t90\tTOTAL\n'
        '5\t1\t1\t1\t2\t2\t400\t302\t80\t20\t70\t15.300\n'
        '5\t1\t1\t1\t3\t1\t20\t320\t80\t20\t-1\t \n';
    final lines = TesseractOcrEngine.parseTesseractTsv(tsv);
    expect(lines.map((l) => l.text), ['INDOMARET', 'TOTAL 15.300']);
    expect(lines[1].confidence, closeTo(0.8, 1e-9));
    expect(lines[1].top, 300);
    expect(ReceiptParser.parse(lines).totalMinor, 15300);
  });
}
