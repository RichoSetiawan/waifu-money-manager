/// Typed failures. Messages are user-facing (Indonesian) and must never
/// contain financial payload, so they are safe to show and to log.
sealed class AppFailure implements Exception {
  const AppFailure(this.code, this.message);
  final String code;
  final String message;

  @override
  String toString() => '$runtimeType($code)';
}

class ValidationFailure extends AppFailure {
  ValidationFailure(this.issues)
      : super('validation', issues.map((i) => i.message).join('\n'));

  final List<ValidationIssue> issues;

  bool has(String issueCode) => issues.any((i) => i.code == issueCode);
}

class ValidationIssue {
  const ValidationIssue(this.code, this.message, {this.field});
  final String code;
  final String message;
  final String? field;

  @override
  String toString() => 'ValidationIssue($code${field == null ? '' : ', $field'})';
}

class NotFoundFailure extends AppFailure {
  const NotFoundFailure(String entity) : super('not_found', '$entity tidak ditemukan.');
}

class ConflictFailure extends AppFailure {
  const ConflictFailure(String message) : super('conflict', message);
}

/// The database key could not be read from secure storage although an
/// encrypted database exists. We must NOT create a fresh database with the
/// same name (TDD §12.4) — the user needs the recovery path instead.
class DatabaseKeyUnavailableFailure extends AppFailure {
  const DatabaseKeyUnavailableFailure()
      : super(
          'db_key_unavailable',
          'Kunci database tidak tersedia. Data lokal tidak dihapus. '
              'Pulihkan dari backup terenkripsi atau periksa secure storage perangkat.',
        );
}

/// Backup/restore problems. The active database is never modified when one
/// of these is thrown (TDD §12.4 "Backup file corrupt").
class BackupFailure extends AppFailure {
  const BackupFailure(super.code, super.message);
}

/// Character content pack is malformed or unsafe. Other packs and the
/// ledger are unaffected (TDD §8.3).
class PackFailure extends AppFailure {
  const PackFailure(String message) : super('pack_invalid', message);
}

/// The database file exists but cannot be opened with the stored key
/// (wrong key, corruption). Recovery = restore an encrypted backup.
class DatabaseUnreadableFailure extends AppFailure {
  const DatabaseUnreadableFailure()
      : super(
          'db_unreadable',
          'Database tidak dapat dibuka dengan kunci perangkat ini. Data lokal tidak dihapus. '
              'Pulihkan dari backup terenkripsi.',
        );
}

/// The SQLite build in use does not provide encryption. Fail closed.
class EncryptionUnavailableFailure extends AppFailure {
  const EncryptionUnavailableFailure()
      : super('cipher_unavailable', 'Modul enkripsi database tidak tersedia. Aplikasi tidak membuka database tanpa enkripsi.');
}
