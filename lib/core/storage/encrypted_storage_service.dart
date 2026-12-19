import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_database.dart';
import 'database_key_manager.dart';
import 'encrypted_draft_media_store.dart';

class EncryptedStorageService {
  static const Set<String> _sensitiveKeyFragments = {
    'password',
    'otp',
    'firebaseidtoken',
    'idtoken',
    'refreshtoken',
    'authtoken',
    'accesstoken',
    'serviceaccount',
    'servicecredential',
    'fcmserverkey',
  };

  final AppDatabase database;
  final DatabaseKeyManager keyManager;
  final Directory _supportDirectory;
  late final EncryptedDraftMediaStore _draftMediaStore =
      EncryptedDraftMediaStore(
        supportDirectory: _supportDirectory,
        keyManager: keyManager,
      );

  EncryptedStorageService({
    required this.database,
    required this.keyManager,
    required Directory supportDirectory,
  }) : _supportDirectory = supportDirectory;

  static Future<EncryptedStorageService> open({
    Directory? databaseDirectory,
    DatabaseKeyManager? keyManager,
    String fileName = 'fe_alkhedma_offline.db',
  }) async {
    final manager = keyManager ?? DatabaseKeyManager();
    final directory =
        databaseDirectory ?? await getApplicationSupportDirectory();
    await directory.create(recursive: true);

    final databaseFile = File(p.join(directory.path, fileName));
    final key = await databaseFile.exists()
        ? manager.requireExistingKey()
        : manager.getOrCreateKey();
    final executor = AppDatabase.openEncryptedConnection(
      databaseDirectory: directory,
      encryptionKey: await key,
      fileName: fileName,
    );
    final db = AppDatabase(executor);
    return EncryptedStorageService(
      database: db,
      keyManager: manager,
      supportDirectory: directory,
    );
  }

  Future<void> upsertCacheMetadata({
    required String ownerUid,
    required String cacheKey,
    required String dataType,
    required DateTime fetchedAt,
    DateTime? expiresAt,
    String? serverVersion,
    DateTime? lastAttemptAt,
    String? lastError,
  }) async {
    _requireOwnerUid(ownerUid);
    _requireIdentifier(cacheKey, 'cacheKey');
    _requireIdentifier(dataType, 'dataType');
    await database
        .into(database.cacheMetadataEntries)
        .insertOnConflictUpdate(
          CacheMetadataEntriesCompanion.insert(
            ownerUid: ownerUid,
            cacheKey: cacheKey,
            dataType: dataType,
            fetchedAt: fetchedAt.toUtc(),
            expiresAt: Value(expiresAt?.toUtc()),
            serverVersion: Value(serverVersion),
            lastAttemptAt: Value(lastAttemptAt?.toUtc()),
            lastError: Value(lastError),
          ),
        );
  }

  Future<CacheMetadataEntry?> getCacheMetadata({
    required String ownerUid,
    required String cacheKey,
  }) {
    _requireOwnerUid(ownerUid);
    _requireIdentifier(cacheKey, 'cacheKey');
    return (database.select(database.cacheMetadataEntries)..where(
          (row) =>
              row.ownerUid.equals(ownerUid) & row.cacheKey.equals(cacheKey),
        ))
        .getSingleOrNull();
  }

  bool isCacheExpired(CacheMetadataEntry entry, {DateTime? now}) {
    final expiry = entry.expiresAt;
    if (expiry == null) return false;
    final currentTime = now ?? DateTime.now().toUtc();
    return !expiry.toUtc().isAfter(currentTime.toUtc());
  }

  Future<void> upsertSearchPage({
    required String ownerUid,
    required String queryKey,
    required List<String> orderedProviderIds,
    required DateTime fetchedAt,
    String pageCursor = '',
  }) async {
    _requireOwnerUid(ownerUid);
    _requireIdentifier(queryKey, 'queryKey');
    await database
        .into(database.cachedSearchPageEntries)
        .insertOnConflictUpdate(
          CachedSearchPageEntriesCompanion.insert(
            ownerUid: ownerUid,
            queryKey: queryKey,
            pageCursor: Value(pageCursor),
            orderedProviderIdsJson: jsonEncode(orderedProviderIds),
            fetchedAt: fetchedAt.toUtc(),
          ),
        );
  }

  Future<void> upsertBookingSnapshot({
    required String ownerUid,
    required String bookingId,
    required String role,
    required String status,
    required int version,
    required Map<String, dynamic> otherPartySummary,
    required DateTime serverUpdatedAt,
    Map<String, dynamic>? appointment,
    Map<String, dynamic>? addressSnapshot,
  }) async {
    _requireOwnerUid(ownerUid);
    _requireIdentifier(bookingId, 'bookingId');
    _validatePersistablePayload(otherPartySummary);
    if (appointment != null) _validatePersistablePayload(appointment);
    if (addressSnapshot != null) _validatePersistablePayload(addressSnapshot);
    await database
        .into(database.bookingSnapshotEntries)
        .insertOnConflictUpdate(
          BookingSnapshotEntriesCompanion.insert(
            ownerUid: ownerUid,
            bookingId: bookingId,
            role: role,
            statusSnapshot: status,
            version: version,
            otherPartySummaryJson: jsonEncode(otherPartySummary),
            appointmentJson: Value(
              appointment == null ? null : jsonEncode(appointment),
            ),
            addressSnapshotJson: Value(
              addressSnapshot == null ? null : jsonEncode(addressSnapshot),
            ),
            serverUpdatedAt: serverUpdatedAt.toUtc(),
          ),
        );
  }

  Future<BookingSnapshotEntry?> getBookingSnapshot({
    required String ownerUid,
    required String bookingId,
  }) {
    _requireOwnerUid(ownerUid);
    _requireIdentifier(bookingId, 'bookingId');
    return (database.select(database.bookingSnapshotEntries)..where(
          (row) =>
              row.ownerUid.equals(ownerUid) & row.bookingId.equals(bookingId),
        ))
        .getSingleOrNull();
  }

  Future<void> upsertDraft({
    required String ownerUid,
    required String draftId,
    required String featureType,
    required String operationType,
    required Map<String, dynamic> payload,
    required DateTime createdAt,
    required DateTime updatedAt,
    String? targetId,
    int? baseBookingVersion,
    DateTime? baseSnapshotAt,
    String state = 'Draft',
    String? lastError,
  }) async {
    _requireOwnerUid(ownerUid);
    _requireIdentifier(draftId, 'draftId');
    _requireIdentifier(featureType, 'featureType');
    _requireIdentifier(operationType, 'operationType');
    _validatePersistablePayload(payload);
    await database
        .into(database.draftEntries)
        .insertOnConflictUpdate(
          DraftEntriesCompanion.insert(
            draftId: draftId,
            ownerUid: ownerUid,
            featureType: featureType,
            operationType: operationType,
            targetId: Value(targetId),
            payloadJson: jsonEncode(payload),
            baseBookingVersion: Value(baseBookingVersion),
            baseSnapshotAt: Value(baseSnapshotAt?.toUtc()),
            state: Value(state),
            createdAt: createdAt.toUtc(),
            updatedAt: updatedAt.toUtc(),
            lastError: Value(lastError),
          ),
        );
  }

  Future<List<DraftEntry>> getDraftsForOwner(String ownerUid) {
    _requireOwnerUid(ownerUid);
    return (database.select(database.draftEntries)
          ..where((row) => row.ownerUid.equals(ownerUid))
          ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]))
        .get();
  }

  Future<void> deleteDraft({
    required String ownerUid,
    required String draftId,
  }) async {
    _requireOwnerUid(ownerUid);
    _requireIdentifier(draftId, 'draftId');
    final mediaReferences =
        await (database.select(database.draftMediaEntries)..where(
              (row) =>
                  row.ownerUid.equals(ownerUid) & row.draftId.equals(draftId),
            ))
            .get();

    await database.transaction(() async {
      await (database.delete(database.draftMediaEntries)..where(
            (row) =>
                row.ownerUid.equals(ownerUid) & row.draftId.equals(draftId),
          ))
          .go();
      await (database.delete(database.draftEntries)..where(
            (row) =>
                row.ownerUid.equals(ownerUid) & row.draftId.equals(draftId),
          ))
          .go();
    });

    for (final reference in mediaReferences) {
      await _draftMediaStore.delete(reference.encryptedFileName);
    }
  }

  Future<void> saveDraftMedia({
    required String ownerUid,
    required String draftId,
    required String mediaId,
    required Uint8List bytes,
    required String mimeType,
    required DateTime createdAt,
  }) async {
    _requireOwnerUid(ownerUid);
    _requireIdentifier(draftId, 'draftId');
    _requireIdentifier(mediaId, 'mediaId');
    _requireIdentifier(mimeType, 'mimeType');

    final draft =
        await (database.select(database.draftEntries)..where(
              (row) =>
                  row.ownerUid.equals(ownerUid) & row.draftId.equals(draftId),
            ))
            .getSingleOrNull();
    if (draft == null) {
      throw StateError('Draft does not belong to the authenticated owner.');
    }

    final oldReference =
        await (database.select(database.draftMediaEntries)..where(
              (row) =>
                  row.ownerUid.equals(ownerUid) & row.mediaId.equals(mediaId),
            ))
            .getSingleOrNull();
    final encryptedFile = await _draftMediaStore.write(
      ownerUid: ownerUid,
      mediaId: mediaId,
      bytes: bytes,
    );

    try {
      await database
          .into(database.draftMediaEntries)
          .insertOnConflictUpdate(
            DraftMediaEntriesCompanion.insert(
              ownerUid: ownerUid,
              mediaId: mediaId,
              draftId: draftId,
              encryptedFileName: encryptedFile.fileName,
              mimeType: mimeType,
              byteSize: bytes.length,
              checksum: encryptedFile.checksum,
              createdAt: createdAt.toUtc(),
            ),
          );
    } catch (_) {
      await _draftMediaStore.delete(encryptedFile.fileName);
      rethrow;
    }

    final previousFileName = oldReference?.encryptedFileName;
    if (previousFileName != null &&
        previousFileName != encryptedFile.fileName) {
      await _draftMediaStore.delete(previousFileName);
    }
  }

  Future<Uint8List?> readDraftMedia({
    required String ownerUid,
    required String mediaId,
  }) async {
    _requireOwnerUid(ownerUid);
    _requireIdentifier(mediaId, 'mediaId');
    final reference =
        await (database.select(database.draftMediaEntries)..where(
              (row) =>
                  row.ownerUid.equals(ownerUid) & row.mediaId.equals(mediaId),
            ))
            .getSingleOrNull();
    if (reference == null) return null;

    return _draftMediaStore.read(
      ownerUid: ownerUid,
      mediaId: mediaId,
      fileName: reference.encryptedFileName,
      checksum: reference.checksum,
    );
  }

  void _requireOwnerUid(String ownerUid) {
    _requireIdentifier(ownerUid, 'ownerUid');
  }

  void _requireIdentifier(String value, String fieldName) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, fieldName, 'Must not be empty.');
    }
  }

  void _validatePersistablePayload(Object? value) {
    if (value is Map) {
      for (final entry in value.entries) {
        final key = entry.key.toString().toLowerCase().replaceAll(
          RegExp(r'[^a-z0-9]'),
          '',
        );
        if (_sensitiveKeyFragments.any(key.contains)) {
          throw ArgumentError(
            'Sensitive credential field cannot be persisted.',
          );
        }
        _validatePersistablePayload(entry.value);
      }
    } else if (value is Iterable) {
      for (final item in value) {
        _validatePersistablePayload(item);
      }
    }
  }
}
