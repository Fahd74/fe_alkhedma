import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import 'app_database.dart';
import 'database_key_manager.dart';

class EncryptedStorageService {
  final AppDatabase database;
  final DatabaseKeyManager keyManager;

  EncryptedStorageService({
    required this.database,
    required this.keyManager,
  });

  static Future<EncryptedStorageService> open({
    required Directory databaseDirectory,
    DatabaseKeyManager? keyManager,
    String fileName = 'fe_alkhedma_offline.db',
  }) async {
    final manager = keyManager ?? DatabaseKeyManager();
    final key = await manager.getOrCreateKey();
    final executor = AppDatabase.openEncryptedConnection(
      databaseDirectory: databaseDirectory,
      encryptionKey: key,
      fileName: fileName,
    );
    final db = AppDatabase(executor);
    return EncryptedStorageService(
      database: db,
      keyManager: manager,
    );
  }

  Future<void> upsertCacheMetadata({
    required String cacheKey,
    required DateTime fetchedAt,
    String? accountId,
    DateTime? expiresAt,
    String? etag,
  }) async {
    await database.into(database.cacheMetadataEntries).insertOnConflictUpdate(
          CacheMetadataEntriesCompanion.insert(
            cacheKey: cacheKey,
            accountId: Value(accountId),
            fetchedAt: fetchedAt,
            expiresAt: Value(expiresAt),
            etag: Value(etag),
          ),
        );
  }

  Future<CacheMetadataEntry?> getCacheMetadata({
    required String cacheKey,
    String? accountId,
  }) async {
    final query = database.select(database.cacheMetadataEntries)
      ..where((t) => t.cacheKey.equals(cacheKey));

    if (accountId == null) {
      query.where((t) => t.accountId.isNull());
    } else {
      query.where((t) => t.accountId.equals(accountId));
    }

    return query.getSingleOrNull();
  }

  bool isCacheExpired(CacheMetadataEntry entry, {DateTime? now}) {
    final expiry = entry.expiresAt;
    if (expiry == null) return false;
    final currentTime = now ?? DateTime.now().toUtc();
    return !expiry.toUtc().isAfter(currentTime.toUtc());
  }

  Future<void> upsertDraft({
    required String accountId,
    required String draftId,
    required String draftType,
    required Map<String, dynamic> payload,
    required DateTime updatedAt,
    bool isDirty = true,
  }) async {
    await database.into(database.draftEntries).insertOnConflictUpdate(
          DraftEntriesCompanion.insert(
            draftId: draftId,
            accountId: accountId,
            draftType: draftType,
            payloadJson: jsonEncode(payload),
            isDirty: Value(isDirty),
            updatedAt: updatedAt,
          ),
        );
  }

  Future<List<DraftEntry>> getDraftsForAccount(String accountId) {
    return (database.select(database.draftEntries)
          ..where((t) => t.accountId.equals(accountId))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<void> clearAccountData(String accountId) async {
    await keyManager.requireExistingKey();
    await database.clearAccountScopedData(accountId);
  }
}
