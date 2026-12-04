import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

class TtsModelFailure implements Exception {
  const TtsModelFailure(this.message);
  final String message;
  @override
  String toString() => 'TtsModelFailure($message)';
}

/// Languages of Supertonic 3 (sherpa-onnx `extra: {lang}`).
const supertonicLanguages = [
  'en', 'ko', 'ja', 'ar', 'bg', 'cs', 'da', 'de', 'el', 'es', 'et', 'fi', 'fr', 'hi', 'hr', 'hu', //
  'id', 'it', 'lt', 'lv', 'nl', 'pl', 'pt', 'ro', 'ru', 'sk', 'sl', 'sv', 'tr', 'uk', 'vi',
];

/// An installed sherpa-onnx voice model: `vits` (Piper/VITS, one language
/// via espeak-ng) or `supertonic` (multilingual, multi-speaker).
class TtsModelInfo {
  const TtsModelInfo({
    required this.id,
    required this.dir,
    required this.modelFile,
    required this.tokensFile,
    this.kind = 'vits',
    this.files = const {},
    this.dataDir,
    this.lexiconFile,
    this.sampleRate,
    this.numSpeakers = 1,
    this.language,
    this.languages = const [],
    this.baseHz,
    this.speakerHz,
    this.speakerFemale,
    this.sizeBytes = 0,
    this.source = 'imported',
  });

  final String id;
  final String dir;

  /// `vits` | `supertonic`.
  final String kind;

  /// Main model file (VITS) / vector estimator (Supertonic).
  final String modelFile;

  /// tokens.txt (VITS) / unicode indexer (Supertonic).
  final String tokensFile;

  /// Supertonic roles → absolute paths.
  final Map<String, String> files;
  final String? dataDir; // espeak-ng-data
  final String? lexiconFile;
  final int? sampleRate;
  final int numSpeakers;
  final String? language;
  final List<String> languages;

  /// Measured median pitch of the model voice (single speaker).
  final double? baseHz;

  /// Measured median pitch per speaker id (multi-speaker models).
  final List<double>? speakerHz;

  /// Voice gender per speaker id, when known (Supertonic 3 ships voice
  /// styles F1–F5 then M1–M5). Pitch alone is not reliable for this.
  final List<bool>? speakerFemale;
  final int sizeBytes;

  /// `bundled` (shipped with the app) or `imported` (chosen by the user).
  final String source;

  bool get isBundled => source == 'bundled';

  bool get isSupertonic => kind == 'supertonic';

  /// Languages this model can speak.
  List<String> get spokenLanguages => languages.isNotEmpty ? languages : [?language];

  /// Unknown language metadata (older VITS installs) = assume yes.
  bool speaks(String lang) => spokenLanguages.isEmpty || spokenLanguages.contains(lang);

  TtsModelInfo copyWith(
          {double? baseHz, List<double>? speakerHz, List<bool>? speakerFemale, int? numSpeakers, String? source}) =>
      TtsModelInfo(
        id: id,
        dir: dir,
        kind: kind,
        modelFile: modelFile,
        tokensFile: tokensFile,
        files: files,
        dataDir: dataDir,
        lexiconFile: lexiconFile,
        sampleRate: sampleRate,
        numSpeakers: numSpeakers ?? this.numSpeakers,
        language: language,
        languages: languages,
        baseHz: baseHz ?? this.baseHz,
        speakerHz: speakerHz ?? this.speakerHz,
        speakerFemale: speakerFemale ?? this.speakerFemale,
        sizeBytes: sizeBytes,
        source: source ?? this.source,
      );

  TtsModelInfo withBaseHz(double hz) => copyWith(baseHz: hz);

  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind,
        'model': p.relative(modelFile, from: dir),
        'tokens': p.relative(tokensFile, from: dir),
        'files': {for (final e in files.entries) e.key: p.relative(e.value, from: dir)},
        if (dataDir != null) 'data_dir': p.relative(dataDir!, from: dir),
        if (lexiconFile != null) 'lexicon': p.relative(lexiconFile!, from: dir),
        'sample_rate': sampleRate,
        'num_speakers': numSpeakers,
        'language': language,
        'languages': languages,
        'base_hz': baseHz,
        'speaker_hz': speakerHz,
        'speaker_female': speakerFemale,
        'source': source,
        'size_bytes': sizeBytes,
      };

  static TtsModelInfo fromJson(Map<String, Object?> j, String dir) {
    String abs(String rel) {
      final full = p.normalize(p.join(dir, rel));
      if (!p.isWithin(dir, full)) throw const TtsModelFailure('Metadata model tidak valid.');
      return full;
    }

    return TtsModelInfo(
      id: j['id'] as String,
      dir: dir,
      kind: (j['kind'] as String?) ?? 'vits',
      modelFile: abs(j['model'] as String),
      tokensFile: abs(j['tokens'] as String),
      files: {for (final e in ((j['files'] as Map?) ?? const {}).entries) e.key as String: abs(e.value as String)},
      dataDir: j['data_dir'] == null ? null : abs(j['data_dir'] as String),
      lexiconFile: j['lexicon'] == null ? null : abs(j['lexicon'] as String),
      sampleRate: (j['sample_rate'] as num?)?.toInt(),
      numSpeakers: (j['num_speakers'] as num?)?.toInt() ?? 1,
      language: j['language'] as String?,
      languages: [for (final l in (j['languages'] as List?) ?? const []) l as String],
      baseHz: (j['base_hz'] as num?)?.toDouble(),
      speakerHz: (j['speaker_hz'] as List?)?.map((v) => (v as num).toDouble()).toList(),
      speakerFemale: (j['speaker_female'] as List?)?.map((v) => v == true).toList(),
      source: (j['source'] as String?) ?? 'imported',
      sizeBytes: (j['size_bytes'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Installs one offline TTS voice model under `<app support>/tts/`.
///
/// Model files are device-local: never in the database or in backups.
/// Imports are validated (path traversal, links, sizes, required files),
/// extracted to a staging folder off the UI isolate and swapped in only
/// when complete, so a broken archive never damages the installed model.
class TtsModelStore {
  TtsModelStore(this.root, {this.maxExtractedBytes = 700 * 1024 * 1024});
  final Directory root;

  static const maxArchiveBytes = 400 * 1024 * 1024;

  /// Upper bound for decompressed content (decompression-bomb guard).
  final int maxExtractedBytes;
  static const maxEntries = 10000;
  static const supertonicMarker = '<supertonic>';
  static const _supertonicGraphs = ['duration_predictor', 'text_encoder', 'vector_estimator', 'vocoder'];
  static const _activeFile = 'active.json';

  Future<TtsModelInfo?> active() async {
    final f = File(p.join(root.path, _activeFile));
    if (!await f.exists()) return null;
    try {
      final j = (jsonDecode(await f.readAsString()) as Map).cast<String, Object?>();
      final dir = p.join(root.path, j['folder'] as String);
      final info = TtsModelInfo.fromJson(j, dir);
      if (!File(info.modelFile).existsSync() || !File(info.tokensFile).existsSync()) return null;
      return info;
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeActive(TtsModelInfo info) async {
    final j = {...info.toJson(), 'folder': p.basename(info.dir)};
    final tmp = File(p.join(root.path, '$_activeFile.tmp'));
    await tmp.writeAsString(jsonEncode(j), flush: true);
    await _retry(() => tmp.rename(p.join(root.path, _activeFile)));
  }

  Future<void> saveBaseHz(TtsModelInfo info, double hz) => _writeActive(info.withBaseHz(hz));

  Future<void> saveCalibration(TtsModelInfo info) => _writeActive(info);

  /// Installs a model archive (`.tar.bz2`, `.tar.gz`, `.tgz`, `.tar`, `.zip`).
  Future<TtsModelInfo> install(File archive) async {
    final size = await archive.length();
    if (size > maxArchiveBytes) throw const TtsModelFailure('File model terlalu besar (maks. 400 MB).');
    await root.create(recursive: true);
    final staging = Directory(p.join(root.path, '.staging-${_nonce()}'));
    try {
      final path = archive.path;
      final stagingPath = staging.path;
      // Decompression and validation are CPU/memory heavy: off the UI isolate.
      final limit = maxExtractedBytes;
      final relModel = await Isolate.run(() => _extract(path, stagingPath, limit));
      final info = await _describe(staging, relModel);
      final previous = await active();
      final target = Directory(p.join(root.path, 'model-${_nonce()}'));
      await _retry(() => staging.rename(target.path));
      final installed = TtsModelInfo.fromJson(info.toJson(), target.path);
      await _writeActive(installed);
      if (previous != null) await _deleteQuietly(Directory(previous.dir));
      return installed;
    } on TtsModelFailure {
      rethrow;
    } catch (_) {
      throw const TtsModelFailure('Model tidak dapat dipasang. Pastikan file adalah model sherpa-onnx (VITS/Piper).');
    } finally {
      if (await staging.exists()) await _deleteQuietly(staging);
    }
  }

  /// Installs a model shipped (already extracted) as app assets: each file
  /// is copied to a staging folder, then swapped in atomically. Speaker
  /// calibration comes from the bundle metadata (measured at build time),
  /// so nothing has to be synthesised on the device.
  Future<TtsModelInfo> installFromAssets({
    required List<String> files,
    required Future<List<int>> Function(String name) load,
    required Map<String, Object?> meta,
  }) async {
    await root.create(recursive: true);
    final staging = Directory(p.join(root.path, '.staging-${_nonce()}'));
    try {
      await staging.create();
      for (final name in files) {
        if (name.contains('/') || name.contains('\\') || name.startsWith('.')) {
          throw TtsModelFailure('Nama file model tidak valid: $name');
        }
        await File(p.join(staging.path, name)).writeAsBytes(await load(name), flush: true);
      }
      var info = await _describe(staging, supertonicMarker);
      final hz = (meta['speaker_hz'] as List?)?.map((v) => (v as num).toDouble()).toList();
      final female = (meta['speaker_female'] as List?)?.map((v) => v == true).toList();
      info = info.copyWith(
        numSpeakers: (meta['num_speakers'] as num?)?.toInt() ?? 1,
        speakerHz: hz,
        speakerFemale: female,
        baseHz: hz == null || hz.isEmpty ? null : hz.reduce((a, b) => a + b) / hz.length,
        source: 'bundled',
      );
      final previous = await active();
      final target = Directory(p.join(root.path, 'model-bundled-${_nonce()}'));
      await _retry(() => staging.rename(target.path));
      final installed = TtsModelInfo.fromJson(info.toJson(), target.path);
      await _writeActive(installed);
      if (previous != null) await _deleteQuietly(Directory(previous.dir));
      return installed;
    } on TtsModelFailure {
      rethrow;
    } catch (_) {
      throw const TtsModelFailure('Model suara bawaan tidak dapat dipasang.');
    } finally {
      if (await staging.exists()) await _deleteQuietly(staging);
    }
  }

  /// Windows may refuse a rename for a moment right after files were
  /// written (e.g. while antivirus scans them); retry briefly.
  static Future<T> _retry<T>(Future<T> Function() op) async {
    for (var attempt = 1;; attempt++) {
      try {
        return await op();
      } on FileSystemException {
        if (attempt >= 12) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 40 * attempt));
      }
    }
  }

  Future<void> remove() async {
    final info = await active();
    final f = File(p.join(root.path, _activeFile));
    if (await f.exists()) await f.delete();
    if (info != null) await _deleteQuietly(Directory(info.dir));
  }

  /// Runs in a background isolate. Returns the model path relative to the
  /// staging folder (after stripping a single top-level folder).
  static String _extract(String archivePath, String stagingPath, int maxExtractedBytes) {
    // Streaming, file-to-file: peak memory stays around one entry instead
    // of archive + decompressed archive (matters on phones: a 130 MB model
    // would otherwise need ~400 MB of RAM).
    final lower = archivePath.toLowerCase();
    final tmpTar = '$stagingPath.tar';
    InputFileStream? input;
    late Archive archive;
    try {
      try {
        if (lower.endsWith('.zip')) {
          input = InputFileStream(archivePath);
          archive = ZipDecoder().decodeStream(input);
        } else {
          var tarPath = archivePath;
          final bz2 = lower.endsWith('.bz2');
          final gz = lower.endsWith('.gz') || lower.endsWith('.tgz');
          if (bz2 || gz) {
            // Bounded decompression: a tiny "bomb" can't expand past the limit.
            final src = InputFileStream(archivePath);
            final dst = OutputFileStream(tmpTar);
            try {
              if (bz2) {
                BZip2Decoder().decodeStream(src, dst, maxOutputSize: maxExtractedBytes);
              } else {
                GZipDecoder().decodeStream(src, dst, maxOutputSize: maxExtractedBytes);
              }
            } finally {
              src.closeSync();
              dst.closeSync();
            }
            tarPath = tmpTar;
          }
          input = InputFileStream(tarPath);
          archive = TarDecoder().decodeStream(input);
        }
      } on ArchiveLimitException {
        throw const TtsModelFailure('Isi model terlalu besar.');
      } on TtsModelFailure {
        rethrow;
      } catch (_) {
        throw const TtsModelFailure('Format arsip tidak dikenali (gunakan .tar.bz2, .tar.gz, atau .zip).');
      }
      return _writeEntries(archive, stagingPath, maxExtractedBytes);
    } finally {
      input?.closeSync();
      try {
        final t = File(tmpTar);
        if (t.existsSync()) t.deleteSync();
      } catch (_) {}
    }
  }

  static String _writeEntries(Archive archive, String stagingPath, int maxExtractedBytes) {
    final files = archive.files.where((f) => f.isFile).toList();
    if (files.isEmpty) throw const TtsModelFailure('Format arsip tidak dikenali (gunakan .tar.bz2, .tar.gz, atau .zip).');
    if (files.length > maxEntries) throw const TtsModelFailure('Arsip berisi terlalu banyak file.');
    // Declared sizes bound each entry's decompression (zip): check the sum
    // before reading anything.
    if (files.fold<int>(0, (s, f) => s + f.size) > maxExtractedBytes) {
      throw const TtsModelFailure('Isi model terlalu besar.');
    }
    for (final f in archive.files) {
      if (f.isSymbolicLink || f.symbolicLink != null) {
        throw TtsModelFailure('Link simbolik tidak diizinkan: ${f.name}');
      }
    }
    // Strip a common top-level folder (typical for release archives).
    final names = [for (final f in files) checkPath(f.name)];
    final firsts = {for (final n in names) n.split('/').first};
    final strip = firsts.length == 1 && names.every((n) => n.contains('/')) ? '${firsts.single}/' : '';

    var total = 0;
    final onnx = <String>[];
    for (var i = 0; i < files.length; i++) {
      final rel = names[i].substring(strip.length);
      if (rel.isEmpty) continue;
      final out = File(p.joinAll([stagingPath, ...rel.split('/')]));
      if (!p.isWithin(stagingPath, out.path)) throw TtsModelFailure('Path tidak aman: ${files[i].name}');
      out.parent.createSync(recursive: true);
      // Entry → file without holding it in memory (decompression of zip
      // entries is bounded by their declared size).
      final sink = OutputFileStream(out.path);
      try {
        files[i].writeContent(sink);
      } finally {
        sink.closeSync();
      }
      total += out.lengthSync();
      if (total > maxExtractedBytes) throw const TtsModelFailure('Isi model terlalu besar.');
      if (!rel.contains('/') && rel.toLowerCase().endsWith('.onnx')) onnx.add(rel);
    }
    // Supertonic: four ONNX graphs + tts.json + unicode indexer + voices.
    bool has(String f) => File(p.join(stagingPath, f)).existsSync();
    if (has('tts.json') && has('unicode_indexer.bin') && has('voice.bin')) {
      for (final role in _supertonicGraphs) {
        if (onnx.where((o) => o.startsWith(role)).length != 1) {
          throw TtsModelFailure('Model Supertonic tidak lengkap: $role*.onnx');
        }
      }
      return supertonicMarker;
    }
    if (onnx.length != 1) {
      throw const TtsModelFailure('Model harus berisi tepat satu file .onnx di folder utamanya.');
    }
    if (!has('tokens.txt')) {
      throw const TtsModelFailure('tokens.txt tidak ditemukan di model.');
    }
    return onnx.single;
  }

  /// Rejects absolute paths, `..`, backslashes, drive letters, NUL.
  static String checkPath(String name) {
    final n = name.replaceAll(RegExp(r'^\./'), '');
    if (n.isEmpty ||
        n.startsWith('/') ||
        n.contains('\\') ||
        n.contains(':') ||
        n.contains('\u0000') ||
        n.split('/').any((s) => s == '..')) {
      throw TtsModelFailure('Path tidak aman: $name');
    }
    return n;
  }

  Future<TtsModelInfo> _describe(Directory dir, String relModel) async {
    if (relModel == supertonicMarker) return _describeSupertonic(dir);
    final modelFile = p.join(dir.path, relModel);
    final dataDir = Directory(p.join(dir.path, 'espeak-ng-data'));
    final lexicon = File(p.join(dir.path, 'lexicon.txt'));
    int? sampleRate;
    var speakers = 1;
    String? language;
    final meta = File('$modelFile.json');
    if (await meta.exists()) {
      try {
        final j = (jsonDecode(await meta.readAsString()) as Map).cast<String, Object?>();
        sampleRate = ((j['audio'] as Map?)?['sample_rate'] as num?)?.toInt();
        speakers = (j['num_speakers'] as num?)?.toInt() ?? 1;
        language = ((j['espeak'] as Map?)?['voice'] as String?) ?? ((j['language'] as Map?)?['code'] as String?);
      } catch (_) {}
    }
    var size = 0;
    await for (final e in dir.list(recursive: true, followLinks: false)) {
      if (e is File) size += await e.length();
    }
    return TtsModelInfo(
      id: p.basenameWithoutExtension(relModel),
      dir: dir.path,
      modelFile: modelFile,
      tokensFile: p.join(dir.path, 'tokens.txt'),
      dataDir: await dataDir.exists() ? dataDir.path : null,
      lexiconFile: await lexicon.exists() ? lexicon.path : null,
      sampleRate: sampleRate,
      numSpeakers: speakers < 1 ? 1 : speakers,
      language: language,
      languages: [?language?.split('-').first],
      sizeBytes: size,
    );
  }

  Future<TtsModelInfo> _describeSupertonic(Directory dir) async {
    final onnx = [
      for (final e in dir.listSync())
        if (e is File && e.path.toLowerCase().endsWith('.onnx')) p.basename(e.path),
    ];
    String graph(String role) => p.join(dir.path, onnx.firstWhere((o) => o.startsWith(role)));
    var size = 0;
    await for (final e in dir.list(recursive: true, followLinks: false)) {
      if (e is File) size += await e.length();
    }
    final files = {
      for (final role in _supertonicGraphs) role: graph(role),
      'tts_json': p.join(dir.path, 'tts.json'),
      'unicode_indexer': p.join(dir.path, 'unicode_indexer.bin'),
      'voice_style': p.join(dir.path, 'voice.bin'),
    };
    return TtsModelInfo(
      id: 'supertonic-3',
      dir: dir.path,
      kind: 'supertonic',
      modelFile: files['vector_estimator']!,
      tokensFile: files['unicode_indexer']!,
      files: files,
      languages: supertonicLanguages,
      sizeBytes: size,
    );
  }

  static Future<void> _deleteQuietly(Directory d) async {
    for (var attempt = 1; attempt <= 10; attempt++) {
      try {
        if (await d.exists()) await d.delete(recursive: true);
        return;
      } on FileSystemException {
        await Future<void>.delayed(Duration(milliseconds: 50 * attempt));
      }
    }
  }

  static String _nonce() {
    final r = Random.secure();
    return List.generate(8, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}
