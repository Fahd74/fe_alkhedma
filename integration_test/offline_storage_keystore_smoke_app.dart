import 'dart:io';
import 'dart:typed_data';

import 'package:fe_alkhedma/core/storage/encrypted_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _testDirectoryName = 'fl_off_01_keystore_process_reopen';
const _ownerUid = 'fl-off-01-keystore-test-owner';
const _draftId = 'keystore-reopen-draft';
const _mediaId = 'keystore-reopen-media';
const _mediaBytes = <int>[0x46, 0x4c, 0x4f, 0x46, 0x46, 0x30, 0x31];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final supportDirectory = await getApplicationSupportDirectory();
  final testDirectory = Directory(
    p.join(supportDirectory.path, _testDirectoryName),
  );
  final phaseMarker = File(
    p.join(testDirectory.path, '.first_process_completed'),
  );

  try {
    if (!await phaseMarker.exists()) {
      await _createEncryptedFixture(testDirectory);
      await phaseMarker.writeAsString('encrypted data created');
      debugPrint('FL_OFF_01_KEYSTORE_PHASE1_PASS');
      runApp(
        const _SmokeResult(
          message: 'Phase 1 passed. Force-stop and relaunch this app.',
        ),
      );
      return;
    }

    await _verifyEncryptedFixture(testDirectory);
    await testDirectory.delete(recursive: true);
    debugPrint('FL_OFF_01_KEYSTORE_PROCESS_REOPEN_PASS');
    runApp(
      const _SmokeResult(
        message: 'Keystore and encrypted data survived process restart.',
      ),
    );
  } catch (error, stackTrace) {
    debugPrint('FL_OFF_01_KEYSTORE_FAILED: $error');
    debugPrintStack(stackTrace: stackTrace);
    exitCode = 1;
    runApp(
      _SmokeResult(message: 'Storage smoke test failed: $error', failed: true),
    );
  }
}

Future<void> _createEncryptedFixture(Directory testDirectory) async {
  if (await testDirectory.exists()) {
    await testDirectory.delete(recursive: true);
  }
  await testDirectory.create(recursive: true);

  final storage = await EncryptedStorageService.open(
    databaseDirectory: testDirectory,
  );
  try {
    final timestamp = DateTime.utc(2026, 12, 14);
    await storage.upsertDraft(
      ownerUid: _ownerUid,
      draftId: _draftId,
      featureType: 'offline_integration_test',
      operationType: 'keystore_reopen',
      payload: const {'marker': 'sqlcipher-keystore-reopen'},
      createdAt: timestamp,
      updatedAt: timestamp,
    );
    await storage.saveDraftMedia(
      ownerUid: _ownerUid,
      draftId: _draftId,
      mediaId: _mediaId,
      bytes: Uint8List.fromList(_mediaBytes),
      mimeType: 'application/octet-stream',
      createdAt: timestamp,
    );
  } finally {
    await storage.database.close();
  }

  final databaseFile = File(
    p.join(testDirectory.path, 'fe_alkhedma_offline.db'),
  );
  final databaseBytes = await databaseFile.readAsBytes();
  if (databaseBytes.length < 15 ||
      String.fromCharCodes(databaseBytes.take(15)) == 'SQLite format 3') {
    throw StateError('Database file is not encrypted by SQLCipher.');
  }
}

Future<void> _verifyEncryptedFixture(Directory testDirectory) async {
  final storage = await EncryptedStorageService.open(
    databaseDirectory: testDirectory,
  );
  try {
    final drafts = await storage.getDraftsForOwner(_ownerUid);
    if (drafts.length != 1 ||
        drafts.single.draftId != _draftId ||
        !drafts.single.payloadJson.contains('sqlcipher-keystore-reopen')) {
      throw StateError(
        'Draft did not survive the application process restart.',
      );
    }

    final media = await storage.readDraftMedia(
      ownerUid: _ownerUid,
      mediaId: _mediaId,
    );
    if (media == null || !_sameBytes(media, _mediaBytes)) {
      throw StateError(
        'Encrypted draft media did not survive process restart.',
      );
    }
  } finally {
    await storage.database.close();
  }
}

bool _sameBytes(List<int> actual, List<int> expected) {
  if (actual.length != expected.length) return false;
  for (var i = 0; i < actual.length; i++) {
    if (actual[i] != expected[i]) return false;
  }
  return true;
}

class _SmokeResult extends StatelessWidget {
  final String message;
  final bool failed;

  const _SmokeResult({required this.message, this.failed = false});

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textDirection: TextDirection.ltr,
            style: TextStyle(color: failed ? Colors.red : Colors.green),
          ),
        ),
      ),
    ),
  );
}
