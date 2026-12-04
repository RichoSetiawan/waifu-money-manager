// Builds an AegisLedger character pack (.zip) from a folder.
//
//   dart run tool/pack_builder.dart <pack-folder> <output.zip>
//
// The folder must contain manifest.json (without "assets" — it is filled
// in here with every file's path + SHA-256) and characters/<id>/...
// See docs/content_pack_spec.md. Use this to make a personal pack with
// your own portraits (PNG/WebP/SVG) and voice clips (WAV/OGG/MP3).
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

const _media = {
  'svg': 'image/svg+xml',
  'png': 'image/png',
  'webp': 'image/webp',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'wav': 'audio/wav',
  'ogg': 'audio/ogg',
  'opus': 'audio/opus',
  'mp3': 'audio/mpeg',
  'm4a': 'audio/mp4',
  'json': 'application/json',
  'txt': 'text/plain',
  'md': 'text/markdown',
};

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('Usage: dart run tool/pack_builder.dart <pack-folder> <output.zip>');
    exit(64);
  }
  final out = await buildPack(Directory(args[0]), File(args[1]));
  stdout.writeln('Wrote ${out.path} (${(out.lengthSync() / 1024).toStringAsFixed(0)} KiB)');
}

Future<File> buildPack(Directory dir, File output) async {
  final manifestFile = File(p.join(dir.path, 'manifest.json'));
  final manifest = (jsonDecode(await manifestFile.readAsString()) as Map).cast<String, Object?>();

  final files = dir
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => p.relative(f.path, from: dir.path).replaceAll(r'\', '/'))
      .where((rel) => rel != 'manifest.json' && !rel.split('/').any((s) => s.startsWith('.')))
      .toList()
    ..sort();

  final assets = <Map<String, Object?>>[];
  final archive = Archive();
  for (final rel in files) {
    final bytes = await File(p.join(dir.path, rel)).readAsBytes();
    final ext = rel.split('.').last.toLowerCase();
    if (!_media.containsKey(ext)) {
      throw StateError('File type not allowed in packs: $rel');
    }
    assets.add({
      'path': rel,
      'sha256': sha256.convert(bytes).toString(),
      'media_type': _media[ext],
      'size': bytes.length,
    });
    archive.addFile(ArchiveFile.bytes(rel, bytes));
  }
  manifest['assets'] = assets;
  final manifestBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest));
  archive.addFile(ArchiveFile.bytes('manifest.json', manifestBytes));

  await output.parent.create(recursive: true);
  await output.writeAsBytes(ZipEncoder().encodeBytes(archive));
  return output;
}
