import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../domain/receipt_parser.dart';

class OcrUnavailable implements Exception {
  const OcrUnavailable(this.message);
  final String message;
}

/// Local OCR engine (TDD §10.1). Implementations must not upload anything
/// and must keep every derived file inside [workDir] (deleted by the
/// caller).
abstract interface class OcrEngine {
  String get name;
  Future<List<OcrLine>> recognize(File image, {required Directory workDir});
}

/// Android: Google ML Kit on-device text recognition (bundled Latin
/// model, works offline from the first install).
class MlKitOcrEngine implements OcrEngine {
  @override
  String get name => 'ML Kit';

  @override
  Future<List<OcrLine>> recognize(File image, {required Directory workDir}) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(image.path));
      return [
        for (final block in result.blocks)
          for (final line in block.lines)
            OcrLine(line.text, confidence: line.confidence, top: line.boundingBox.top, left: line.boundingBox.left),
      ];
    } finally {
      await recognizer.close();
    }
  }
}

/// Desktop: Tesseract CLI as a sidecar (`tesseract` on PATH or in the
/// usual install folders). Runs without a shell, arguments are a list.
class TesseractOcrEngine implements OcrEngine {
  TesseractOcrEngine({this.executable});

  /// Explicit path; null = auto-detect.
  final String? executable;
  String? _resolved;
  String? _langs;

  @override
  String get name => 'Tesseract';

  static List<String> get _candidates => [
    if (Platform.isWindows) ...[
      r'C:\Program Files\Tesseract-OCR\tesseract.exe',
      r'C:\Program Files (x86)\Tesseract-OCR\tesseract.exe',
      if (Platform.environment['LOCALAPPDATA'] case final l?) p.join(l, 'Programs', 'Tesseract-OCR', 'tesseract.exe'),
    ],
    if (Platform.isMacOS) ...['/opt/homebrew/bin/tesseract', '/usr/local/bin/tesseract'],
    if (Platform.isLinux) ...['/usr/bin/tesseract', '/usr/local/bin/tesseract'],
    'tesseract',
  ];

  Future<String> _exe() async {
    if (_resolved != null) return _resolved!;
    for (final c in [?executable, ..._candidates]) {
      if (c != 'tesseract' && !File(c).existsSync()) continue;
      try {
        final r = await Process.run(c, const ['--version']).timeout(const Duration(seconds: 10));
        if (r.exitCode == 0) return _resolved = c;
      } catch (_) {}
    }
    throw const OcrUnavailable(
      'Tesseract tidak ditemukan. Di desktop, pasang Tesseract OCR (dengan bahasa Indonesia "ind") lalu coba lagi.',
    );
  }

  Future<String> _languages(String exe) async {
    if (_langs != null) return _langs!;
    try {
      final r = await Process.run(exe, const ['--list-langs']);
      final available = const LineSplitter().convert('${r.stdout}').map((s) => s.trim()).toSet();
      final langs = [if (available.contains('ind')) 'ind', if (available.contains('eng')) 'eng'];
      return _langs = langs.isEmpty ? 'eng' : langs.join('+');
    } catch (_) {
      return _langs = 'eng';
    }
  }

  @override
  Future<List<OcrLine>> recognize(File image, {required Directory workDir}) async {
    final exe = await _exe();
    final prepared = await prepareForOcr(image, workDir);
    final r = await Process.run(
      exe,
      [prepared.path, 'stdout', '-l', await _languages(exe), '--psm', '4', 'tsv'],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    ).timeout(const Duration(seconds: 90));
    if (r.exitCode != 0) throw const OcrUnavailable('Tesseract gagal membaca gambar.');
    return parseTesseractTsv('${r.stdout}');
  }

  /// Groups TSV words (level 5) into lines with mean confidence (0..1).
  static List<OcrLine> parseTesseractTsv(String tsv) {
    final groups = <String, ({List<String> words, List<double> confs, double top, double left})>{};
    final order = <String>[];
    for (final row in const LineSplitter().convert(tsv).skip(1)) {
      final c = row.split('\t');
      if (c.length < 12 || c[0] != '5') continue;
      final text = c.sublist(11).join('\t').trim();
      if (text.isEmpty) continue;
      final key = '${c[1]}/${c[2]}/${c[3]}/${c[4]}';
      final top = double.tryParse(c[7]) ?? 0;
      final left = double.tryParse(c[6]) ?? 0;
      final conf = double.tryParse(c[10]) ?? -1;
      final g = groups[key];
      if (g == null) {
        order.add(key);
        groups[key] = (words: [text], confs: [if (conf >= 0) conf / 100], top: top, left: left);
      } else {
        g.words.add(text);
        if (conf >= 0) g.confs.add(conf / 100);
        groups[key] = (
          words: g.words,
          confs: g.confs,
          top: top < g.top ? top : g.top,
          left: left < g.left ? left : g.left,
        );
      }
    }
    return [
      for (final k in order)
        OcrLine(
          groups[k]!.words.join(' '),
          confidence: groups[k]!.confs.isEmpty
              ? null
              : groups[k]!.confs.reduce((a, b) => a + b) / groups[k]!.confs.length,
          top: groups[k]!.top,
          left: groups[k]!.left,
        ),
    ];
  }
}

/// Fixes EXIF orientation, downsizes huge photos and converts to grayscale
/// PNG inside [workDir] (TDD §10.2 step 3). Runs off the UI isolate. Falls
/// back to the original file if the format can't be decoded.
Future<File> prepareForOcr(File image, Directory workDir) async {
  final out = p.join(workDir.path, 'prepared.png');
  final bytes = await image.readAsBytes();
  final ok = await Isolate.run(() {
    final header = img.findDecoderForData(bytes)?.startDecode(bytes);
    if (header == null || header.width * header.height > 50 * 1000 * 1000) return false;
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return false;
    var im = img.bakeOrientation(decoded);
    final longest = im.width > im.height ? im.width : im.height;
    if (longest > 2400) {
      im = im.width >= im.height ? img.copyResize(im, width: 2400) : img.copyResize(im, height: 2400);
    }
    im = img.grayscale(im);
    File(out).writeAsBytesSync(img.encodePng(im));
    return true;
  });
  return ok ? File(out) : image;
}

/// No engine on this platform (e.g. web).
class UnsupportedOcrEngine implements OcrEngine {
  @override
  String get name => '-';

  @override
  Future<List<OcrLine>> recognize(File image, {required Directory workDir}) async =>
      throw const OcrUnavailable('Scan struk belum didukung di platform ini.');
}
