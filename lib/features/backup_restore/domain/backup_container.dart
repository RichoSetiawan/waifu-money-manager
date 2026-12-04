import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// `AELBACKUP` container (TDD §12.2).
///
/// ```text
/// magic "AELBACKUP" (9) | version u8 | header_len u32 BE | header JSON (UTF-8)
/// | AES-256-GCM ciphertext | GCM tag (16)
/// ```
///
/// The plaintext header (KDF params, salt, nonce, timestamps) is passed as
/// AAD, so any tampering with it fails authentication. The key is derived
/// from a user passphrase with Argon2id — never from the device DB key, so
/// a backup can be restored on another device (TDD §12.2).
abstract final class BackupContainer {
  static const magic = 'AELBACKUP';
  static const containerVersion = 1;
  static const fileExtension = 'ael';
  static const minPassphraseLength = 10;

  /// OWASP 2024 minimum for Argon2id: m=19 MiB, t=2, p=1.
  static const defaultKdf = KdfParams(memoryKib: 19456, iterations: 2, parallelism: 1);

  /// Hard limits applied to headers read from untrusted files so a crafted
  /// backup cannot make the app allocate gigabytes or spin for minutes.
  static const maxMemoryKib = 262144; // 256 MiB
  static const maxIterations = 10;
  static const maxParallelism = 4;
  static const maxHeaderBytes = 4096;

  static Future<Uint8List> seal({
    required List<int> payload,
    required String passphrase,
    KdfParams kdf = defaultKdf,
    DateTime? createdAtUtc,
    Map<String, Object?> extraHeader = const {},
    Random? random,
  }) async {
    final rnd = random ?? Random.secure();
    final salt = _randomBytes(rnd, 16);
    final nonce = _randomBytes(rnd, 12);
    final header = <String, Object?>{
      'format_version': containerVersion,
      'kdf': {
        'id': 'argon2id',
        'memory_kib': kdf.memoryKib,
        'iterations': kdf.iterations,
        'parallelism': kdf.parallelism,
        'salt': base64Encode(salt),
      },
      'cipher': 'aes-256-gcm',
      'nonce': base64Encode(nonce),
      'compression': 'gzip',
      'created_at': (createdAtUtc ?? DateTime.now().toUtc()).toIso8601String(),
      ...extraHeader,
    };
    final headerBytes = utf8.encode(jsonEncode(header));
    final prefix = _prefix(headerBytes);

    final key = await _deriveKey(passphrase, salt, kdf);
    final box = await AesGcm.with256bits().encrypt(
      gzip.encode(payload),
      secretKey: key,
      nonce: nonce,
      aad: prefix,
    );
    return Uint8List.fromList([...prefix, ...box.cipherText, ...box.mac.bytes]);
  }

  /// Reads the header without decrypting (for previews and validation).
  static BackupHeader readHeader(List<int> bytes) => _parse(bytes).header;

  /// Authenticates and decrypts. Throws [BackupFormatException] for
  /// malformed files and [BackupAuthException] for a wrong passphrase or
  /// any modification of the file.
  static Future<Uint8List> open(List<int> bytes, String passphrase) async {
    final parsed = _parse(bytes);
    final h = parsed.header;
    final body = bytes.sublist(parsed.bodyOffset);
    if (body.length < 16) throw const BackupFormatException('Isi backup terpotong.');
    final cipherText = body.sublist(0, body.length - 16);
    final mac = Mac(body.sublist(body.length - 16));
    final key = await _deriveKey(passphrase, h.salt, h.kdf);
    final List<int> clear;
    try {
      clear = await AesGcm.with256bits().decrypt(
        SecretBox(cipherText, nonce: h.nonce, mac: mac),
        secretKey: key,
        aad: bytes.sublist(0, parsed.bodyOffset),
      );
    } on SecretBoxAuthenticationError {
      throw const BackupAuthException();
    }
    try {
      return Uint8List.fromList(gzip.decode(clear));
    } on FormatException {
      throw const BackupFormatException('Isi backup rusak.');
    }
  }

  static List<int> _prefix(List<int> headerBytes) {
    final len = ByteData(4)..setUint32(0, headerBytes.length, Endian.big);
    return [...ascii.encode(magic), containerVersion, ...len.buffer.asUint8List(), ...headerBytes];
  }

  static ({BackupHeader header, int bodyOffset}) _parse(List<int> bytes) {
    const fixed = 9 + 1 + 4;
    if (bytes.length < fixed || ascii.decode(bytes.sublist(0, 9), allowInvalid: true) != magic) {
      throw const BackupFormatException('Bukan file backup AegisLedger.');
    }
    final version = bytes[9];
    if (version != containerVersion) {
      throw BackupFormatException('Versi format backup ($version) tidak didukung oleh aplikasi ini.');
    }
    final headerLen = ByteData.sublistView(Uint8List.fromList(bytes.sublist(10, 14))).getUint32(0, Endian.big);
    if (headerLen == 0 || headerLen > maxHeaderBytes || fixed + headerLen > bytes.length) {
      throw const BackupFormatException('Header backup tidak valid.');
    }
    final Map<String, Object?> json;
    try {
      json = (jsonDecode(utf8.decode(bytes.sublist(fixed, fixed + headerLen))) as Map).cast<String, Object?>();
    } catch (_) {
      throw const BackupFormatException('Header backup tidak valid.');
    }
    return (header: BackupHeader.fromJson(json), bodyOffset: fixed + headerLen);
  }

  static Future<SecretKey> _deriveKey(String passphrase, List<int> salt, KdfParams p) {
    final algo = Argon2id(
      parallelism: p.parallelism,
      memory: p.memoryKib,
      iterations: p.iterations,
      hashLength: 32,
    );
    return algo.deriveKey(secretKey: SecretKey(utf8.encode(passphrase)), nonce: salt);
  }

  static List<int> _randomBytes(Random r, int n) => List<int>.generate(n, (_) => r.nextInt(256));
}

class KdfParams {
  const KdfParams({required this.memoryKib, required this.iterations, required this.parallelism});
  final int memoryKib;
  final int iterations;
  final int parallelism;
}

class BackupHeader {
  const BackupHeader({
    required this.kdf,
    required this.salt,
    required this.nonce,
    required this.createdAtUtc,
    required this.raw,
  });

  final KdfParams kdf;
  final List<int> salt;
  final List<int> nonce;
  final DateTime createdAtUtc;
  final Map<String, Object?> raw;

  factory BackupHeader.fromJson(Map<String, Object?> j) {
    try {
      if (j['format_version'] != BackupContainer.containerVersion) throw const FormatException();
      if (j['cipher'] != 'aes-256-gcm' || j['compression'] != 'gzip') throw const FormatException();
      final kdf = (j['kdf'] as Map).cast<String, Object?>();
      if (kdf['id'] != 'argon2id') throw const FormatException();
      final params = KdfParams(
        memoryKib: kdf['memory_kib'] as int,
        iterations: kdf['iterations'] as int,
        parallelism: kdf['parallelism'] as int,
      );
      if (params.memoryKib < 8 * params.parallelism ||
          params.memoryKib > BackupContainer.maxMemoryKib ||
          params.iterations < 1 ||
          params.iterations > BackupContainer.maxIterations ||
          params.parallelism < 1 ||
          params.parallelism > BackupContainer.maxParallelism) {
        throw const FormatException();
      }
      final salt = base64Decode(kdf['salt'] as String);
      final nonce = base64Decode(j['nonce'] as String);
      if (salt.length < 16 || nonce.length != 12) throw const FormatException();
      return BackupHeader(
        kdf: params,
        salt: salt,
        nonce: nonce,
        createdAtUtc: DateTime.parse(j['created_at'] as String).toUtc(),
        raw: j,
      );
    } catch (_) {
      throw const BackupFormatException('Header backup tidak valid atau parameter keamanan di luar batas.');
    }
  }
}

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);
  final String message;
  @override
  String toString() => 'BackupFormatException';
}

class BackupAuthException implements Exception {
  const BackupAuthException();
  String get message => 'Passphrase salah atau file backup telah diubah/rusak.';
  @override
  String toString() => 'BackupAuthException';
}
