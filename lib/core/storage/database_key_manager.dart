import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DatabaseKeyException implements Exception {
  final String code;
  final String message;

  const DatabaseKeyException({required this.code, required this.message});

  @override
  String toString() => 'DatabaseKeyException($code): $message';
}

class DatabaseKeyManager {
  static const String _dbKeyStorageKey = 'fe_alkhedma_drift_sqlcipher_key_v1';

  final FlutterSecureStorage _secureStorage;
  final Random _random;

  DatabaseKeyManager({
    FlutterSecureStorage? secureStorage,
    Random? random,
  })  : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            ),
        _random = random ?? Random.secure();

  Future<String> getOrCreateKey() async {
    final existing = await _secureStorage.read(key: _dbKeyStorageKey);
    if (existing != null && existing.trim().isNotEmpty) {
      _validateKeyFormat(existing);
      return existing;
    }

    final generatedKey = _generate256BitHexKey();
    await _secureStorage.write(key: _dbKeyStorageKey, value: generatedKey);
    return generatedKey;
  }

  Future<String> requireExistingKey() async {
    final existing = await _secureStorage.read(key: _dbKeyStorageKey);
    if (existing == null || existing.trim().isNotEmpty == false) {
      throw const DatabaseKeyException(
        code: 'MISSING_ENCRYPTION_KEY',
        message: 'Encryption key is missing from secure storage.',
      );
    }
    _validateKeyFormat(existing);
    return existing;
  }

  Future<void> clearKey() async {
    await _secureStorage.delete(key: _dbKeyStorageKey);
  }

  void _validateKeyFormat(String key) {
    final bytes = _decodeHex(key);
    if (bytes.length != 32) {
      throw const DatabaseKeyException(
        code: 'INVALID_ENCRYPTION_KEY',
        message: 'Encryption key length is invalid.',
      );
    }
  }

  String _generate256BitHexKey() {
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  List<int> _decodeHex(String hex) {
    final clean = hex.trim();
    if (clean.length % 2 != 0) {
      throw const DatabaseKeyException(
        code: 'INVALID_ENCRYPTION_KEY',
        message: 'Encryption key hex format is malformed.',
      );
    }
    final result = <int>[];
    for (var i = 0; i < clean.length; i += 2) {
      final byte = int.tryParse(clean.substring(i, i + 2), radix: 16);
      if (byte == null) {
        throw const DatabaseKeyException(
          code: 'INVALID_ENCRYPTION_KEY',
          message: 'Encryption key contains non-hexadecimal characters.',
        );
      }
      result.add(byte);
    }
    return result;
  }

  String encodePayloadForStorage(Map<String, dynamic> data) {
    return jsonEncode(data);
  }
}
