import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

import 'database_key_manager.dart';

part 'app_database.g.dart';

class CacheMetadataEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get cacheKey => text()();
  TextColumn get accountId => text().nullable()();
  DateTimeColumn get fetchedAt => dateTime()();
  DateTimeColumn get expiresAt => dateTime().nullable()();
  TextColumn get etag => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {cacheKey, accountId},
      ];
}

class ProviderSearchCacheEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get queryKey => text()();
  TextColumn get providerId => text()();
  TextColumn get payloadJson => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get cachedAt => dateTime()();
}

class ReviewCacheEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get reviewId => text()();
  TextColumn get targetId => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {reviewId},
      ];
}

class BookingSnapshotEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get accountId => text()();
  TextColumn get bookingId => text()();
  TextColumn get statusSnapshot => text()();
  IntColumn get expectedVersion => integer().withDefault(const Constant(0))();
  TextColumn get payloadJson => text()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {accountId, bookingId},
      ];
}

class AccountProfileCacheEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get accountId => text()();
  TextColumn get role => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {accountId},
      ];
}

class DraftEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get draftId => text()();
  TextColumn get accountId => text()();
  TextColumn get draftType => text()();
  TextColumn get payloadJson => text()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {accountId, draftId},
      ];
}

class DraftMediaEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mediaId => text()();
  TextColumn get draftId => text()();
  TextColumn get accountId => text()();
  TextColumn get encryptedFilePath => text()();
  TextColumn get mimeType => text()();
  IntColumn get sizeBytes => integer()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {accountId, mediaId},
      ];
}

@DriftDatabase(
  tables: [
    CacheMetadataEntries,
    ProviderSearchCacheEntries,
    ReviewCacheEntries,
    BookingSnapshotEntries,
    AccountProfileCacheEntries,
    DraftEntries,
    DraftMediaEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 1) {
            await m.createAll();
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  Future<void> clearAccountScopedData(String accountId) async {
    await transaction(() async {
      await (delete(cacheMetadataEntries)
            ..where((t) => t.accountId.equals(accountId)))
          .go();
      await (delete(bookingSnapshotEntries)
            ..where((t) => t.accountId.equals(accountId)))
          .go();
      await (delete(accountProfileCacheEntries)
            ..where((t) => t.accountId.equals(accountId)))
          .go();
      await (delete(draftEntries)..where((t) => t.accountId.equals(accountId)))
          .go();
      await (delete(draftMediaEntries)
            ..where((t) => t.accountId.equals(accountId)))
          .go();
    });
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
        final check = rawDb.select('PRAGMA cipher_version;');
        if (check.isEmpty) {
          throw const DatabaseKeyException(
            code: 'SQLCIPHER_UNAVAILABLE',
            message: 'SQLCipher PRAGMA cipher_version returned no result.',
          );
        }
        rawDb.execute('PRAGMA foreign_keys = ON;');
      },
    );
  }
}
