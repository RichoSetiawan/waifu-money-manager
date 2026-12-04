// Imports your own character art into the fan pack sources.
//
//   dart run tool/fan_pack/import_art.dart <folder> [--ffmpeg path/to/ffmpeg]
//
// <folder> is laid out like a pack: characters/<id>/sprites/<expression>.<ext>
// and characters/<id>/expressions/<expression>.<ext>. Supported input:
// PNG/JPG/WebP images and WebM/GIF/MP4 animations. Everything is converted
// to WebP (animations → animated WebP; transparency kept), downscaled to a
// sensible size, and written to tool/fan_pack/custom/<id>/... . The source
// folder is only read, never changed.
//
// generate.dart always includes tool/fan_pack/custom/, so regenerating the
// pack never drops your art again.
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

const expressions = ['neutral', 'happy', 'proud', 'worried', 'angry', 'shocked'];
const folders = ['sprites', 'expressions'];
const stillExt = {'png', 'jpg', 'jpeg', 'webp'};
const motionExt = {'webm', 'gif', 'mp4'};

/// Animated WebP attempts, best first: (longest side px, fps, quality).
/// A clip falls through to the next one while it is larger than
/// [maxAnimBytes], so long animations stay reasonable in the APK.
const animSteps = [(768, 12, 65), (640, 10, 60), (512, 10, 55), (448, 8, 50)];
const maxAnimBytes = 8 * 1024 * 1024;
const stillMaxSide = 1600;
const stillQuality = 88;

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/fan_pack/import_art.dart <folder> [--ffmpeg path]');
    exit(64);
  }
  final src = Directory(args.first);
  final i = args.indexOf('--ffmpeg');
  final ffmpeg = i >= 0 && i + 1 < args.length ? args[i + 1] : (Platform.environment['FFMPEG'] ?? 'ffmpeg');
  final ffprobe = p.join(p.dirname(ffmpeg), 'ffprobe${p.extension(ffmpeg)}');
  final chars = Directory(p.join(src.path, 'characters'));
  if (!chars.existsSync()) {
    stderr.writeln('Tidak ada folder characters/ di ${src.path}');
    exit(66);
  }
  final out = Directory(p.join('tool', 'fan_pack', 'custom'));
  final tmp = Directory.systemTemp.createTempSync('aegis_art_');
  final converted = <String, List<int>>{}; // source sha1 → webp bytes
  var files = 0, bytes = 0;

  try {
    for (final dir in chars.listSync().whereType<Directory>().toList()..sort((a, b) => a.path.compareTo(b.path))) {
      final id = p.basename(dir.path);
      if (!RegExp(r'^[a-z0-9_]+$').hasMatch(id)) continue;
      for (final folder in folders) {
        final inDir = Directory(p.join(dir.path, folder));
        if (!inDir.existsSync()) continue;
        final target = Directory(p.join(out.path, id, folder));
        final inputs = <String, File>{};
        for (final f in inDir.listSync().whereType<File>()) {
          final name = p.basenameWithoutExtension(f.path).toLowerCase();
          final ext = p.extension(f.path).replaceFirst('.', '').toLowerCase();
          if (!stillExt.contains(ext) && !motionExt.contains(ext)) continue;
          if (!expressions.contains(name)) {
            stdout.writeln('  lewati $id/$folder/${p.basename(f.path)} (bukan ekspresi: ${expressions.join(', ')})');
            continue;
          }
          inputs[name] = f;
        }
        if (inputs.isEmpty) continue;
        // Re-import replaces this folder's custom art completely.
        if (target.existsSync()) target.deleteSync(recursive: true);
        target.createSync(recursive: true);
        for (final e in inputs.entries) {
          final data = e.value.readAsBytesSync();
          final key = sha1.convert(data).toString();
          final webp = converted[key] ??= await _convert(ffmpeg, ffprobe, e.value, tmp, '$id/$folder/${e.key}');
          File(p.join(target.path, '${e.key}.webp')).writeAsBytesSync(webp);
          files++;
          bytes += webp.length;
        }
      }
    }
  } finally {
    tmp.deleteSync(recursive: true);
  }
  stdout.writeln('Selesai: $files file → ${out.path} (${converted.length} unik, '
      '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB sebelum deduplikasi). '
      'Jalankan: dart run tool/fan_pack/generate.dart');
}

Future<List<int>> _convert(String ffmpeg, String ffprobe, File f, Directory tmp, String label) async {
  final ext = p.extension(f.path).replaceFirst('.', '').toLowerCase();
  final out = File(p.join(tmp.path, 'out.webp'));
  if (stillExt.contains(ext)) {
    await _run(ffmpeg, [
      '-v', 'error', '-y', '-i', f.path, //
      '-vf', "scale='min($stillMaxSide,iw)':'min($stillMaxSide,ih)':force_original_aspect_ratio=decrease:flags=lanczos",
      '-frames:v', '1', '-c:v', 'libwebp', '-quality', '$stillQuality', out.path,
    ]);
    final b = out.readAsBytesSync();
    stdout.writeln('  $label: gambar → ${(b.length / 1024).round()} KB');
    return b;
  }
  // WebM keeps its alpha channel only with the libvpx decoders.
  final codec = (await _run(ffprobe, [
    '-v', 'error', '-select_streams', 'v:0', '-show_entries', 'stream=codec_name', '-of', 'csv=p=0', f.path, //
  ]))
      .trim();
  final decoder = switch (codec) { 'vp8' => ['-c:v', 'libvpx'], 'vp9' => ['-c:v', 'libvpx-vp9'], _ => <String>[] };
  List<int>? best;
  for (final (side, fps, q) in animSteps) {
    await _run(ffmpeg, [
      '-v', 'error', '-y', ...decoder, '-i', f.path, '-an', //
      '-vf', "fps=$fps,scale='min($side,iw)':'min($side,ih)':force_original_aspect_ratio=decrease:flags=lanczos,format=yuva420p",
      '-c:v', 'libwebp_anim', '-quality', '$q', '-compression_level', '4', '-loop', '0', out.path,
    ]);
    best = out.readAsBytesSync();
    stdout.writeln('  $label: animasi ${side}px ${fps}fps q$q → ${(best.length / 1024).round()} KB');
    if (best.length <= maxAnimBytes) break;
  }
  return best!;
}

Future<String> _run(String exe, List<String> args) async {
  final r = await Process.run(exe, args);
  if (r.exitCode != 0) {
    throw ProcessException(exe, args, '${r.stderr}'.trim(), r.exitCode);
  }
  return '${r.stdout}';
}
