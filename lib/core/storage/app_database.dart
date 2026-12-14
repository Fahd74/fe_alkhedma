import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

import 'database_key_manager.dart';

part 'app_database.g.dart';

class CachedProviderSummaryEntries extends Table {
  TextColumn get ownerUid => text()();
  TextColumn get providerId => text()();
  TextColumn get displayName => text()();
  TextColumn get photoRef => text().nullable()();
  TextColumn get categoryId => text()();
  TextColumn get governorateId => text()();
  IntColumn get startingPricePiastres => integer()();
  RealColumn get rating => real().nullable()();
  IntColumn get reviewCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get serverUpdatedAt => dateTime()();

  @override
  String get tableName => 'cached_provider_summaries';

  @override
  Set<Column> get primaryKey => {ownerUid, providerId};
}

class CachedSearchPageEntries extends Table {
  TextColumn get ownerUid => text()();
  TextColumn get queryKey => text()();

  /// Empty string represents the first page; API cursors are opaque strings.
  TextColumn get pageCursor => text().withDefault(const Constant(''))();

  TextColumn get orderedProviderIdsJson => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  String get tableName => 'cached_search_pages';

  @override
  Set<Column> get primaryKey => {ownerUid, queryKey, pageCursor};
}

class CachedProviderDetailEntries extends Table {
  TextColumn get ownerUid => text()();
  TextColumn get providerId => text()();
  TextColumn get profileFieldsJson => text()();
  TextColumn get serviceSnapshotJson => text()();
  TextColumn get coverageSummaryJson => text()();
  TextColumn get scheduleSummaryJson => text()();
  DateTimeColumn get serverUpdatedAt => dateTime()();

  @override
  String get tableName => 'cached_provider_details';

  @override
  Set<Column> get primaryKey => {ownerUid, providerId};
}

class CachedProviderReviewEntries extends Table {
  TextColumn get ownerUid => text()();
  TextColumn get reviewId => text()();
  TextColumn get providerId => text()();
  RealColumn get rating => real()();
  TextColumn get comment => text()();
  TextColumn get reply => text().nullable()();
  DateTimeColumn get serverUpdatedAt => dateTime()();

  @override
  String get tableName => 'cached_provider_reviews';

  @override
  Set<Column> get primaryKey => {ownerUid, reviewId};
}

class BookingSnapshotEntries extends Table {
  TextColumn get ownerUid => text()();
  TextColumn get bookingId => text()();
  TextColumn get role => text()();
  TextColumn get statusSnapshot => text()();
  IntColumn get version => integer()();
  TextColumn get otherPartySummaryJson => text()();
  TextColumn get appointmentJson => text().nullable()();
  TextColumn get addressSnapshotJson => text().nullable()();
  DateTimeColumn get serverUpdatedAt => dateTime()();

  @override
  String get tableName => 'cached_bookings';

  @override
  Set<Column> get primaryKey => {ownerUid, bookingId};
}

class AccountProfileCacheEntries extends Table {
  TextColumn get ownerUid => text()();
  TextColumn get fixedRole => text()();
  TextColumn get displayFieldsJson => text()();
  TextColumn get profilePayloadJson => text()();
  DateTimeColumn get serverUpdatedAt => dateTime()();

  @override
  String get tableName => 'cached_account_profile';

  @override
  Set<Column> get primaryKey => {ownerUid};
}

class CacheMetadataEntries extends Table {
  TextColumn get ownerUid => text()();
  TextColumn get cacheKey => text()();
  TextColumn get dataType => text()();
  DateTimeColumn get fetchedAt => dateTime()();
  DateTimeColumn get expiresAt => dateTime().nullable()();
  TextColumn get serverVersion => text().nullable()();
  DateTimeColumn get lastAttemptAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  String get tableName => 'cache_metadata';

  @override
  Set<Column> get primaryKey => {ownerUid, cacheKey};
}

class DraftEntries extends Table {
  TextColumn get draftId => text()();
  TextColumn get ownerUid => text()();
  TextColumn get featureType => text()();
  TextColumn get operationType => text()();
  TextColumn get targetId => text().nullable()();
  TextColumn get payloadJson => text()();
  IntColumn get baseBookingVersion => integer().nullable()();
  DateTimeColumn get baseSnapshotAt => dateTime().nullable()();
  TextColumn get state => text().withDefault(const Constant('Draft'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get lastError => text().nullable()();

  @override
  String get tableName => 'drafts';

  @override
  Set<Column> get primaryKey => {ownerUid, draftId};
}

class DraftMediaEntries extends Table {
  TextColumn get ownerUid => text()();
  TextColumn get mediaId => text()();
  TextColumn get draftId => text()();

  /// Opaque filename relative to the app-private encrypted draft-media folder.
  TextColumn get encryptedFileName => text()();

  TextColumn get mimeType => text()();
  IntColumn get byteSize => integer()();
  TextColumn get checksum => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  String get tableName => 'draft_media';

  @override
  Set<Column> get primaryKey => {ownerUid, mediaId};
}

class SyncMetadataEntries extends Table {
  TextColumn get ownerUid => text()();
  TextColumn get scopeKey => text()();
  DateTimeColumn get lastSuccessfulSyncAt => dateTime().nullable()();
  DateTimeColumn get lastAttemptAt => dateTime().nullable()();
  TextColumn get lastErrorCode => text().nullable()();

  @override
  String get tableName => 'sync_metadata';

  @override
  Set<Column> get primaryKey => {ownerUid, scopeKey};
}

@DriftDatabase(
  tables: [
    CachedProviderSummaryEntries,
    CachedSearchPageEntries,
    CachedProviderDetailEntries,
    CachedProviderReviewEntries,
    BookingSnapshotEntries,
    AccountProfileCacheEntries,
    CacheMetadataEntries,
    DraftEntries,
    DraftMediaEntries,
    SyncMetadataEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator migrator) async {
      await migrator.createAll();
      await _createIndexes();
    },
    onUpgrade: (Migrator migrator, int from, int to) async {
      if (from < 1) {
        await migrator.createAll();
      }
      await _createIndexes();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );

  Future<void> _createIndexes() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS cached_provider_summaries_owner_category_governorate
      ON cached_provider_summaries(owner_uid, category_id, governorate_id)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS cached_provider_reviews_owner_provider
      ON cached_provider_reviews(owner_uid, provider_id)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS cached_bookings_owner_status_updated
      ON cached_bookings(owner_uid, status_snapshot, server_updated_at)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS cache_metadata_expires_at
      ON cache_metadata(expires_at)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS drafts_owner_state_updated
      ON drafts(owner_uid, state, updated_at)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS draft_media_owner_draft
      ON draft_media(owner_uid, draft_id)
    ''');
  }

  static QueryExecutor openEncryptedConnection({
    required Directory databaseDirectory,
    required String encryptionKey,
    String fileName = 'fe_alkhedma_offline.db',
  }) {
    final normalizedKey = encryptionKey.trim();
    if (normalizedKey.isEmpty) {
      throw const DatabaseKeyException(
        code: 'MISSING_ENCRYPTION_KEY',
        message: 'Cannot open encrypted database without an encryption key.',
      );
    }

    final file = File(p.join(databaseDirectory.path, fileName));
    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        final escapedKey = normalizedKey.replaceAll("'", "''");
        rawDb.execute("PRAGMA key = '$escapedKey';");
        final cipherVersion = rawDb.select('PRAGMA cipher_version;');
        if (cipherVersion.isEmpty ||
            cipherVersion.single.values.first?.toString().isEmpty != false) {
          throw const DatabaseKeyException(
            code: 'SQLCIPHER_UNAVAILABLE',
            message:
                'The configured SQLite native asset does not provide SQLCipher.',
          );
        }
        rawDb.execute('PRAGMA foreign_keys = ON;');
      },
    );
  }
}
