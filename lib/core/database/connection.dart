import 'dart:io';

import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../errors/failures.dart';
import '../security/database_key_provider.dart';
import 'app_database.dart';

const databaseFileName = 'aegis_ledger.db';

Future<Directory> appDataDirectory() async {
  final dir = await getApplicationSupportDirectory();
  await dir.create(recursive: true);
  return dir;
}

/// Opens the encrypted application database.
///
/// Encryption uses SQLite3MultipleCiphers, selected through the `sqlite3`
/// package build hook (see `hooks:` in pubspec.yaml) — not the legacy
/// `sqlcipher_flutter_libs` approach (ADR-004).
Future<AppDatabase> openAppDatabase({required SecretStore secrets, Directory? directory}) async {
  // Checked here (main isolate) so the failure keeps its type; errors
  // thrown inside Drift's background isolate arrive wrapped.
  final probe = sqlite3.openInMemory();
  try {
    if (!hasCipherSupport(probe)) throw const EncryptionUnavailableFailure();
  } finally {
    probe.close();
  }

  final dir = directory ?? await appDataDirectory();
  final file = File(p.join(dir.path, databaseFileName));

  final key = await DatabaseKeyProvider(secrets).obtainKey(databaseExists: await file.exists());

  final db = AppDatabase(NativeDatabase.createInBackground(
    file,
    setup: (raw) => applyEncryption(raw, key),
  ));

  // Force the connection open now so key/cipher problems surface during
  // bootstrap (recovery screen) instead of on the first user action.
  try {
    await db.customSelect('SELECT 1').get();
  } catch (e) {
    await db.close().catchError((_) {});
    if (e is AppFailure) rethrow;
    throw const DatabaseUnreadableFailure();
  }
  return db;
}

/// Moves an unreadable database (and its journal files) aside instead of
/// deleting it, so data is never destroyed by a recovery attempt. Returns
/// the new file name.
Future<String?> quarantineDatabase({Directory? directory, DateTime? nowUtc}) async {
  final dir = directory ?? await appDataDirectory();
  final file = File(p.join(dir.path, databaseFileName));
  if (!await file.exists()) return null;
  final stamp = (nowUtc ?? DateTime.now().toUtc()).toIso8601String().replaceAll(RegExp(r'[^0-9]'), '');
  final target = '$databaseFileName.unreadable-$stamp';
  for (final suffix in ['-wal', '-shm', '-journal']) {
    final side = File('${file.path}$suffix');
    if (await side.exists()) await side.rename(p.join(dir.path, '$target$suffix'));
  }
  await file.rename(p.join(dir.path, target));
  return target;
}

/// Must run before any other statement on the connection.
void applyEncryption(Database raw, String hexKey) {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(hexKey)) {
    throw ArgumentError('Invalid database key format');
  }
  if (!hasCipherSupport(raw)) {
    // Fail closed: never silently fall back to an unencrypted database.
    throw const EncryptionUnavailableFailure();
  }
  raw.execute("PRAGMA key = '$hexKey';");
  // Wrong key / corrupt file throws here ("file is not a database").
  raw.select('SELECT count(*) FROM sqlite_master;');
}

/// SQLite3MultipleCiphers answers `PRAGMA cipher` with the active cipher
/// name; vanilla SQLite returns no rows.
bool hasCipherSupport(Database raw) {
  final rows = raw.select('PRAGMA cipher;');
  return rows.isNotEmpty && (rows.first.values.first?.toString().isNotEmpty ?? false);
}
