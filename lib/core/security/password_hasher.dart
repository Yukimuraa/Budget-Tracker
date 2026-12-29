import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Password hashing and verification using PBKDF2-HMAC-SHA256 with a unique
/// per-password 16-byte random salt.
class PasswordHasher {
  PasswordHasher({this.iterations = 100000});

  static const String _scheme = 'pbkdf2_sha256';
  static const int _saltBytes = 16;
  static const int _hashBits = 256;

  final int iterations;

  Pbkdf2 get _algorithm => Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: _hashBits,
      );

  /// Generates a salted PBKDF2-HMAC-SHA256 hash string.
  /// Format: `pbkdf2_sha256$<iterations>$<base64Salt>$<base64Hash>`.
  Future<String> hash(String password) async {
    final salt = SecretKeyData.random(length: _saltBytes).bytes;
    final derived = await _algorithm.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    final hashBytes = await derived.extractBytes();
    return '$_scheme\$$iterations\$${base64Url.encode(salt)}\$${base64Url.encode(hashBytes)}';
  }

  /// Verifies [password] against a stored [encodedHash] using constant-time comparison.
  Future<bool> verify(String password, String encodedHash) async {
    final parts = encodedHash.split(r'$');
    if (parts.length != 4 || parts[0] != _scheme) {
      return false;
    }

    final parsedIterations = int.tryParse(parts[1]);
    if (parsedIterations == null || parsedIterations <= 0) {
      return false;
    }

    late final Uint8List salt;
    late final Uint8List expectedBytes;
    try {
      salt = base64Url.decode(parts[2]);
      expectedBytes = base64Url.decode(parts[3]);
    } on FormatException {
      return false;
    }

    final algo = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: parsedIterations,
      bits: expectedBytes.length * 8,
    );
    final derived = await algo.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    final actualBytes = await derived.extractBytes();
    return _constantTimeEquals(actualBytes, expectedBytes);
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
