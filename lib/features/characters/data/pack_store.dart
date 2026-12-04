import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../../../core/errors/failures.dart';
import '../domain/character_models.dart';
import '../domain/pack_parser.dart';

class DirectoryPackReader implements PackReader {
  DirectoryPackReader(this.root);
  final Directory root;

  String resolve(String relative) {
    PackParser.checkRelativePath(relative);
    return p.joinAll([root.path, ...relative.split('/')]);
  }

  @override
  Future<String> readText(String path) => File(resolve(path)).readAsString();
}

class InstalledPack {
  const InstalledPack({required this.row, required this.pack, required this.reader});
  final InstalledPackRow row;
  final CharacterPack pack;
  final DirectoryPackReader reader;
}

/// Installs, loads and removes character content packs (TDD §8.3).
///
/// Packs live in `<app support>/packs/<pack_id>/`, never next to the
/// database. Installs are staged in a temp folder and swapped in only after
/// full validation, so a bad pack can never damage an installed one.
class PackStore {
  PackStore(this._db, {required this.root});

  final AppDatabase _db;
  final Directory root;

  static const maxZipBytes = 200 * 1024 * 1024;
  static const maxEntries = 3000;
  static const maxEntryBytes = 25 * 1024 * 1024;
  static const maxTotalBytes = 300 * 1024 * 1024;

  // Pack operations on the same folder are serialised: providers can ask
  // for the bundled pack again while a slow first install (phones,
  // emulators) is still running, and two installs must never race on the
  // same staging/rename steps.
  static final _tails = <String, Future<void>>{};

  Future<T> _serial<T>(Future<T> Function() body) {
    final key = p.canonicalize(root.path);
    final job = (_tails[key] ?? Future<void>.value()).then((_) => body());
    _tails[key] = job.then((_) {}, onError: (_) {});
    return job;
  }

  /// Installs the pack shipped inside the app if missing or outdated.
  /// Keeps the user's enabled/disabled choice.
  Future<void> ensureBundled(List<int> zipBytes) => _serial(() => _ensureBundled(zipBytes));

  Future<void> _ensureBundled(List<int> zipBytes) async {
    final manifest = _manifestFromZip(_decode(zipBytes));
    final existing = await (_db.select(_db.installedPacks)..where((r) => r.packId.equals(manifest.packId)))
        .getSingleOrNull();
    final dirOk = Directory(p.join(root.path, manifest.packId)).existsSync();
    if (existing != null && existing.version >= manifest.version && dirOk) return;
    await _install(zipBytes, source: 'bundled');
  }

  /// Validates and installs a pack zip. Throws [PackFailure] on any problem;
  /// in that case nothing on disk or in the database has changed.
  Future<PackManifest> install(List<int> zipBytes, {String source = 'imported'}) =>
      _serial(() => _install(zipBytes, source: source));

  Future<PackManifest> _install(List<int> zipBytes, {required String source}) async {
    if (zipBytes.length > maxZipBytes) throw const PackFailure('File pack terlalu besar (maks. 200 MB).');
    final archive = _decode(zipBytes);
    final manifest = _manifestFromZip(archive);
    final files = _validateEntries(archive, manifest);

    await root.create(recursive: true);
    final staging = Directory(p.join(root.path, '.staging-${_nonce()}'));
    try {
      for (final e in files.entries) {
        final out = File(p.joinAll([staging.path, ...e.key.split('/')]));
        await out.parent.create(recursive: true);
        await out.writeAsBytes(e.value, flush: true);
      }
      // Full semantic validation (profiles, dialogues, tiers...).
      final pack = await PackParser.load(DirectoryPackReader(staging));

      final target = Directory(p.join(root.path, manifest.packId));
      final backup = Directory(p.join(root.path, '.old-${manifest.packId}-${_nonce()}'));
      if (await target.exists()) await _retry(() => target.rename(backup.path));
      try {
        await _retry(() => staging.rename(target.path));
      } catch (_) {
        if (await backup.exists()) await _retry(() => backup.rename(target.path));
        rethrow;
      }
      if (await backup.exists()) await _deleteQuietly(backup);

      final existing =
          await (_db.select(_db.installedPacks)..where((r) => r.packId.equals(manifest.packId))).getSingleOrNull();
      await _db.into(_db.installedPacks).insertOnConflictUpdate(InstalledPacksCompanion.insert(
            packId: manifest.packId,
            version: manifest.version,
            displayName: manifest.displayName,
            manifestSha256: crypto.sha256.convert(files['manifest.json']!).toString(),
            licenseJson: jsonEncode({
              'owner': manifest.license.owner,
              'permission': manifest.license.permission,
              'usage_scope': manifest.license.usageScope,
              'redistribution': manifest.license.redistribution,
              if (manifest.license.attribution != null) 'attribution': manifest.license.attribution,
            }),
            source: source,
            installedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
            enabled: Value(existing?.enabled ?? true),
          ));
      return pack.manifest;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const PackFailure('Pack tidak dapat dipasang. Pack lain tidak terpengaruh.');
    } finally {
      if (await staging.exists()) await _deleteQuietly(staging);
    }
  }

  /// Loads every enabled pack. A pack that fails to load is skipped (and
  /// reported through [onError]) without affecting the others.
  Future<List<InstalledPack>> loadEnabled({void Function(String packId, Object error)? onError}) =>
      _serial(() => _loadEnabled(onError: onError));

  Future<List<InstalledPack>> _loadEnabled({void Function(String packId, Object error)? onError}) async {
    final rows = await (_db.select(_db.installedPacks)..where((r) => r.enabled.equals(true))).get();
    final out = <InstalledPack>[];
    for (final row in rows) {
      try {
        final reader = DirectoryPackReader(Directory(p.join(root.path, row.packId)));
        out.add(InstalledPack(row: row, pack: await PackParser.load(reader), reader: reader));
      } catch (e) {
        onError?.call(row.packId, e);
      }
    }
    return out;
  }

  Stream<List<InstalledPackRow>> watchInstalled() =>
      (_db.select(_db.installedPacks)..orderBy([(r) => OrderingTerm.asc(r.displayName)])).watch();

  Future<void> setEnabled(String packId, bool enabled) async {
    await (_db.update(_db.installedPacks)..where((r) => r.packId.equals(packId)))
        .write(InstalledPacksCompanion(enabled: Value(enabled)));
  }

  /// Removes pack files and metadata. Ledger data, goals and achievements
  /// are never touched (TDD §8.3).
  Future<void> uninstall(String packId) => _serial(() => _uninstall(packId));

  Future<void> _uninstall(String packId) async {
    final dir = Directory(p.join(root.path, packId));
    if (p.canonicalize(dir.parent.path) != p.canonicalize(root.path)) {
      throw const PackFailure('ID pack tidak valid.');
    }
    await (_db.delete(_db.installedPacks)..where((r) => r.packId.equals(packId))).go();
    await (_db.delete(_db.characterPreferences)..where((r) => r.characterKey.like('$packId/%'))).go();
    if (await dir.exists()) await _retry(() => dir.delete(recursive: true));
  }

  // ----------------------------------------------------------------- helpers

  Archive _decode(List<int> bytes) {
    try {
      return ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const PackFailure('File bukan zip pack yang valid.');
    }
  }

  PackManifest _manifestFromZip(Archive archive) {
    final entry = archive.findFile('manifest.json');
    if (entry == null) throw const PackFailure('manifest.json tidak ditemukan di root zip.');
    if (entry.size > 2 * 1024 * 1024) throw const PackFailure('manifest.json terlalu besar.');
    final bytes = entry.readBytes();
    if (bytes == null) throw const PackFailure('manifest.json tidak terbaca.');
    return PackParser.parseManifest(utf8.decode(bytes, allowMalformed: false));
  }

  /// Returns path → bytes after zip-slip, size, symlink, hash and
  /// completeness checks.
  Map<String, List<int>> _validateEntries(Archive archive, PackManifest manifest) {
    final out = <String, List<int>>{};
    var total = 0;
    var count = 0;
    for (final f in archive.files) {
      if (!f.isFile) continue;
      if (f.symbolicLink != null) throw PackFailure('Symlink tidak diizinkan: ${f.name}');
      if (++count > maxEntries) throw const PackFailure('Pack berisi terlalu banyak file.');
      final name = f.name;
      if (name != 'manifest.json') {
        PackParser.checkRelativePath(name);
        if (!manifest.assets.containsKey(name)) throw PackFailure('File tidak terdaftar di manifest: $name');
      }
      // Declared size first (cheap zip-bomb guard), actual size after.
      if (f.size > maxEntryBytes) throw PackFailure('File terlalu besar: $name');
      final bytes = f.readBytes();
      if (bytes == null || bytes.length > maxEntryBytes) throw PackFailure('File tidak valid: $name');
      total += bytes.length;
      if (total > maxTotalBytes) throw const PackFailure('Total ukuran pack melebihi batas.');
      if (out.containsKey(name)) throw PackFailure('File ganda: $name');
      if (name != 'manifest.json' && crypto.sha256.convert(bytes).toString() != manifest.assets[name]) {
        throw PackFailure('Hash tidak cocok: $name');
      }
      out[name] = bytes;
    }
    for (final asset in manifest.assets.keys) {
      if (!out.containsKey(asset)) throw PackFailure('Asset hilang dari zip: $asset');
    }
    return out;
  }

  /// Windows briefly locks freshly written files/folders (antivirus,
  /// search indexer), making rename/delete fail with "access denied".
  /// Retry with backoff before giving up.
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

  static Future<void> _deleteQuietly(Directory d) async {
    try {
      await _retry(() => d.delete(recursive: true));
    } catch (_) {
      // Leftover temp folders are harmless (dot-prefixed, never loaded).
    }
  }

  static String _nonce() {
    final r = Random.secure();
    return List.generate(8, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}
