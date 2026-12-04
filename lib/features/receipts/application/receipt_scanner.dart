import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../../core/ids.dart';
import '../data/ocr_engines.dart';
import '../domain/receipt_parser.dart';

/// Zero-retention temporary storage for receipt images (TDD §10.2–10.3).
///
/// Every scan gets its own folder under `<cache>/receipts_tmp/` that is
/// deleted in `finally`, whether OCR succeeds, fails or is cancelled.
/// Leftovers from a crash are removed at startup. Nothing here is ever put
/// in the database or a backup, and files outside this folder (the user's
/// originals) are never deleted.
class ReceiptTempStore {
  ReceiptTempStore(this._cacheRoot, {IdGenerator? ids}) : _ids = ids ?? uuidV4;

  final Future<Directory> Function() _cacheRoot;
  final IdGenerator _ids;
  static const folder = 'receipts_tmp';

  Future<Directory> _root() async => Directory(p.join((await _cacheRoot()).path, folder));

  Future<T> withSession<T>(Future<T> Function(Directory dir) body) async {
    final dir = Directory(p.join((await _root()).path, _ids()));
    await dir.create(recursive: true);
    try {
      return await body(dir);
    } finally {
      await _delete(dir);
    }
  }

  /// Removes folders left behind by a crash. Returns how many were removed.
  Future<int> cleanupStale() async {
    final root = await _root();
    if (!await root.exists()) return 0;
    var n = 0;
    await for (final e in root.list(followLinks: false)) {
      await _delete(e);
      n++;
    }
    return n;
  }

  /// Deletes [path] only if it lies inside the app's own cache root (e.g.
  /// a copy made by an image picker). User originals are never touched.
  Future<bool> deleteIfAppOwned(String path) async {
    final cache = p.canonicalize((await _cacheRoot()).path);
    final target = p.canonicalize(path);
    if (!p.isWithin(cache, target)) return false;
    final f = File(target);
    if (await f.exists()) {
      await _delete(f);
      return true;
    }
    return false;
  }

  static Future<void> _delete(FileSystemEntity e) async {
    for (var attempt = 1; attempt <= 8; attempt++) {
      try {
        if (await e.exists()) await e.delete(recursive: true);
        return;
      } on FileSystemException {
        await Future<void>.delayed(Duration(milliseconds: 40 * attempt));
      }
    }
  }
}

/// Scan pipeline: bytes → private temp copy → local OCR → parser → draft
/// candidates. Never posts a transaction; the user confirms everything.
class ReceiptScanner {
  ReceiptScanner({required OcrEngine engine, required ReceiptTempStore temp, DateTime Function()? clock})
    : _engine = engine,
      _temp = temp,
      _clock = clock ?? (() => DateTime.now().toUtc());

  final OcrEngine _engine;
  final ReceiptTempStore _temp;
  final DateTime Function() _clock;

  static const maxBytes = 25 * 1024 * 1024;
  static const maxPixels = 50 * 1000 * 1000;
  static const _extensions = {'jpg', 'jpeg', 'png', 'webp', 'bmp', 'heic', 'tif', 'tiff'};

  String get engineName => _engine.name;

  Future<ReceiptScan> scanBytes(Uint8List bytes, {String? fileName}) async {
    if (bytes.isEmpty) throw const OcrUnavailable('File gambar kosong.');
    if (bytes.length > maxBytes) throw const OcrUnavailable('Gambar terlalu besar (maks. 25 MB).');
    // Header-only check: a small file can declare enormous dimensions and
    // exhaust memory when decoded (decompression bomb).
    img.DecodeInfo? info;
    try {
      info = img.findDecoderForData(bytes)?.startDecode(bytes);
    } catch (_) {
      throw const OcrUnavailable('Gambar rusak atau resolusinya terlalu besar.');
    }
    if (info != null && info.width * info.height > maxPixels) {
      throw const OcrUnavailable('Resolusi gambar terlalu besar. Gunakan foto biasa (maks. 50 MP).');
    }
    var ext = (fileName == null ? '' : p.extension(fileName).replaceFirst('.', '')).toLowerCase();
    if (!_extensions.contains(ext)) ext = 'jpg';
    return _temp.withSession((dir) async {
      final input = File(p.join(dir.path, 'input.$ext'));
      await input.writeAsBytes(bytes, flush: true);
      final lines = await _engine.recognize(input, workDir: dir);
      return ReceiptParser.parse(lines, nowUtc: _clock());
    });
  }
}
