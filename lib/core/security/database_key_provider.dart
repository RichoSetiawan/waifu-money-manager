import 'dart:math';

import '../errors/failures.dart';

/// Minimal port over OS secure storage so key lifecycle logic is testable.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// Database encryption key lifecycle (TDD §12.1):
/// - random 256-bit key per installation;
/// - stored only in platform secure storage;
/// - if the key is missing but an encrypted database already exists, we
///   fail with [DatabaseKeyUnavailableFailure] and NEVER create a fresh
///   database that would shadow the user's data.
class DatabaseKeyProvider {
  DatabaseKeyProvider(this._store, {Random? random}) : _random = random ?? Random.secure();

  static const storageKey = 'aegis_ledger.db_key.v1';

  final SecretStore _store;
  final Random _random;

  Future<String> obtainKey({required bool databaseExists}) async {
    final existing = await _store.read(storageKey);
    if (existing != null && _isValid(existing)) return existing;
    if (databaseExists) throw const DatabaseKeyUnavailableFailure();

    final key = _generate();
    await _store.write(storageKey, key);
    // Read back: some keystores fail silently; never open with a key we
    // could not persist, or the database would be unreadable next launch.
    final check = await _store.read(storageKey);
    if (check != key) throw const DatabaseKeyUnavailableFailure();
    return key;
  }

  String _generate() {
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static bool _isValid(String k) => RegExp(r'^[0-9a-f]{64}$').hasMatch(k);
}
