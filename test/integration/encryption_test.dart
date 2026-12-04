import 'dart:io';

import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:aegis_ledger/core/database/connection.dart';
import 'package:aegis_ledger/core/errors/failures.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// Milestone 0 spike (ADR-004): proves the sqlite3mc build hook is active
/// on this host and that the encrypted connection behaves as designed.
void main() {
  late Directory dir;
  const key = '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
  const wrongKey = 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';

  setUp(() => dir = Directory.systemTemp.createTempSync('aegis_enc_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('linked SQLite is SQLite3MultipleCiphers', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    expect(hasCipherSupport(db), isTrue, reason: 'hooks.user_defines.sqlite3.source must be sqlite3mc');
  });

  test('data on disk is encrypted and needs the right key', () async {
    final file = File(p.join(dir.path, 'enc.db'));

    final app = AppDatabase(NativeDatabase(file, setup: (raw) => applyEncryption(raw, key)));
    await app.customStatement("INSERT INTO app_settings (key, value_json, updated_at) VALUES ('secret', '\"Rp15.000 Warung Sri\"', 0)");
    await app.close();

    final bytes = file.readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'), reason: 'plain SQLite header means no encryption');
    expect(String.fromCharCodes(bytes), isNot(contains('Warung Sri')));

    // Right key reopens.
    final again = AppDatabase(NativeDatabase(file, setup: (raw) => applyEncryption(raw, key)));
    final row = await again.customSelect("SELECT value_json FROM app_settings WHERE key = 'secret'").getSingle();
    expect(row.read<String>('value_json'), contains('Warung Sri'));
    await again.close();

    // Wrong key fails instead of yielding an empty/new database.
    final raw = sqlite3.open(file.path);
    addTearDown(raw.close);
    expect(() => applyEncryption(raw, wrongKey), throwsA(isA<SqliteException>()));

    // Without a key the file is unreadable too.
    final noKey = sqlite3.open(file.path);
    addTearDown(noKey.close);
    expect(() => noKey.select('SELECT * FROM app_settings'), throwsA(isA<SqliteException>()));
  });

  test('malformed key is rejected before touching the database', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    expect(() => applyEncryption(db, "abc'; DROP TABLE x; --"), throwsArgumentError);
  });

  test('EncryptionUnavailableFailure is a typed, user-facing failure', () {
    const f = EncryptionUnavailableFailure();
    expect(f.code, 'cipher_unavailable');
    expect(f.message, isNotEmpty);
  });
}
