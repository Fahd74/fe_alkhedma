import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import 'database_key_manager.dart';

class EncryptedDraftMediaFile {
  final String fileName;
  final String checksum;

  const EncryptedDraftMediaFile({
    required this.fileName,
    required this.checksum,
  });
}

class EncryptedDraftMediaStore {
  static const List<int> _magic = [0x46, 0x4c, 0x44, 0x4d, 0x01]; // FLDM v1
  static const int _nonceLength = 12;
  static const int _tagLength = 16;

  final Directory _directory;
  final DatabaseKeyManager _keyManager;
  final Random _random;
  final AesGcm _cipher;
  final Sha256 _hash;

  EncryptedDraftMediaStore({
    required Directory supportDirectory,
    required DatabaseKeyManager keyManager,
    Random? random,
  }) : _directory = Directory(p.join(supportDirectory.path, 'draft_media')),
       _keyManager = keyManager,
       _random = random ?? Random.secure(),
       _cipher = AesGcm.with256bits(),
       _hash = Sha256();

  Future<EncryptedDraftMediaFile> write({
    required String ownerUid,
    required String mediaId,
    required Uint8List bytes,
  }) async {
    _requireIdentifier(ownerUid, 'ownerUid');
    _requireIdentifier(mediaId, 'mediaId');
    if (bytes.isEmpty) {
      throw ArgumentError.value(
        bytes,
        'bytes',
        'Draft media must not be empty.',
      );
    }

    final key = await _keyManager.getOrCreateDraftMediaKey();
    final aad = _associatedData(ownerUid, mediaId);
    final box = await _cipher.encrypt(
      bytes,
      secretKey: SecretKey(_keyManager.decodeHexKey(key)),
      nonce: _cipher.newNonce(),
      aad: aad,
    );
    final encryptedBytes = Uint8List.fromList([
      ..._magic,
      ...box.nonce,
      ...box.cipherText,
      ...box.mac.bytes,
    ]);

    await _directory.create(recursive: true);
    final fileName = '${_randomHex(16)}.enc';
    await File(
      p.join(_directory.path, fileName),
    ).writeAsBytes(encryptedBytes, flush: true);
    final digest = await _hash.hash(encryptedBytes);
    return EncryptedDraftMediaFile(
      fileName: fileName,
      checksum: _hex(digest.bytes),
    );
  }

  Future<Uint8List> read({
    required String ownerUid,
    required String mediaId,
    required String fileName,
    required String checksum,
  }) async {
    _requireIdentifier(ownerUid, 'ownerUid');
    _requireIdentifier(mediaId, 'mediaId');
    final file = File(p.join(_directory.path, _validateFileName(fileName)));
    final encryptedBytes = await file.readAsBytes();
    final actualChecksum = _hex((await _hash.hash(encryptedBytes)).bytes);
    if (actualChecksum != checksum) {
      throw const FormatException('Encrypted draft media checksum mismatch.');
    }

    if (encryptedBytes.length < _magic.length + _nonceLength + _tagLength ||
        !_hasMagic(encryptedBytes)) {
      throw const FormatException('Encrypted draft media header is invalid.');
    }

    final nonceStart = _magic.length;
    final cipherStart = nonceStart + _nonceLength;
    final tagStart = encryptedBytes.length - _tagLength;
    final box = SecretBox(
      encryptedBytes.sublist(cipherStart, tagStart),
      nonce: encryptedBytes.sublist(nonceStart, cipherStart),
      mac: Mac(encryptedBytes.sublist(tagStart)),
    );
    final key = await _keyManager.requireExistingDraftMediaKey();
    final clearBytes = await _cipher.decrypt(
      box,
      secretKey: SecretKey(_keyManager.decodeHexKey(key)),
      aad: _associatedData(ownerUid, mediaId),
    );
    return Uint8List.fromList(clearBytes);
  }

  Future<void> delete(String fileName) async {
    final file = File(p.join(_directory.path, _validateFileName(fileName)));
    if (await file.exists()) {
      await file.delete();
    }
  }

  String _validateFileName(String fileName) {
    if (!RegExp(r'^[a-f0-9]{32}\.enc$').hasMatch(fileName)) {
      throw const FormatException('Encrypted draft media filename is invalid.');
    }
    return fileName;
  }

  bool _hasMagic(List<int> bytes) {
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) return false;
    }
    return true;
  }

  List<int> _associatedData(String ownerUid, String mediaId) =>
      utf8.encode('fe_alkhedma/draft-media/v1/$ownerUid/$mediaId');

  String _randomHex(int byteCount) {
    return List<int>.generate(
      byteCount,
      (_) => _random.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  String _hex(List<int> bytes) =>
      bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

  void _requireIdentifier(String value, String fieldName) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, fieldName, 'Must not be empty.');
    }
  }
}
