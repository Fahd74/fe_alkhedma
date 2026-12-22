import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:fe_alkhedma/core/storage/storage.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_repository.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_request.dart';
import 'package:fe_alkhedma/features/chat/data/chat_draft_persistence.dart';
import 'package:fe_alkhedma/features/chat/domain/chat_draft.dart';
import 'package:fe_alkhedma/features/reviews/data/review_draft_persistence.dart';
import 'package:fe_alkhedma/features/reviews/domain/review_draft.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  group('DatabaseKeyManager', () {
    test(
      'requires an existing key instead of generating a replacement',
      () async {
        final manager = DatabaseKeyManager(
          secureStorage: _InMemorySecureStorage(),
        );

        await expectLater(
          manager.requireExistingKey(),
          throwsA(
            isA<DatabaseKeyException>().having(
              (error) => error.code,
              'code',
              'MISSING_ENCRYPTION_KEY',
            ),
          ),
        );
      },
    );

    test('creates separate reusable 256-bit database and media keys', () async {
      final storage = _InMemorySecureStorage();
      final manager = DatabaseKeyManager(secureStorage: storage);

      final databaseKey = await manager.getOrCreateKey();
      final reusedDatabaseKey = await manager.getOrCreateKey();
      final mediaKey = await manager.getOrCreateDraftMediaKey();
      final reusedMediaKey = await manager.getOrCreateDraftMediaKey();

      expect(databaseKey, hasLength(64));
      expect(reusedDatabaseKey, databaseKey);
      expect(mediaKey, hasLength(64));
      expect(reusedMediaKey, mediaKey);
      expect(mediaKey, isNot(databaseKey));
    });
  });

  group('AppDatabase schema and owner isolation', () {
    late Directory supportDirectory;
    late AppDatabase database;
    late EncryptedStorageService storage;

    setUp(() async {
      supportDirectory = await Directory.systemTemp.createTemp(
        'alkhedma-offline-',
      );
      database = AppDatabase(NativeDatabase.memory());
      storage = EncryptedStorageService(
        database: database,
        keyManager: DatabaseKeyManager(secureStorage: _InMemorySecureStorage()),
        supportDirectory: supportDirectory,
      );
    });

    tearDown(() async {
      await database.close();
      if (await supportDirectory.exists()) {
        await supportDirectory.delete(recursive: true);
      }
    });

    test(
      'booking retry metadata round trips and stays owner isolated',
      () async {
        final drafts = EncryptedBookingDraftPersistence(storage);
        final first = DateTime.utc(2026, 12, 22, 10);
        const draft = BookingRequestDraft(
          providerId: 'p1',
          providerServiceId: 's1',
        );
        await drafts.save(
          ownerUid: 'u1',
          draftId: 'd1',
          draft: draft,
          createdAt: first,
          updatedAt: first,
          idempotencyKey: 'key-1',
          firstAttemptAt: first,
        );
        final restored = await drafts.loadLatest(
          ownerUid: 'u1',
          providerId: 'p1',
        );
        expect(restored?.idempotencyKey, 'key-1');
        expect(restored?.firstAttemptAt, first);
        expect(restored?.retryStateKnown, isTrue);
        expect(
          await drafts.loadLatest(ownerUid: 'u2', providerId: 'p1'),
          isNull,
        );
        await storage.upsertDraft(
          ownerUid: 'u2',
          draftId: 'legacy',
          featureType: 'booking',
          operationType: 'create',
          targetId: 'p1',
          payload: draft.toJson(),
          createdAt: first,
          updatedAt: first,
        );
        expect(
          (await drafts.loadLatest(
            ownerUid: 'u2',
            providerId: 'p1',
          ))?.retryStateKnown,
          isFalse,
        );
      },
    );

    test('review draft attempt time and key are isolated by owner', () async {
      final drafts = EncryptedReviewDraftPersistence(storage);
      final time = DateTime.utc(2026, 12, 22, 10);
      const id = 'review_reply_review-1';
      await drafts.save(
        ownerUid: 'uid-a',
        targetId: 'review-1',
        isReply: true,
        draft: ReviewDraft(
          draftId: id,
          replyText: 'a',
          idempotencyKey: 'key-a',
          firstAttemptAt: time,
        ),
      );
      await drafts.save(
        ownerUid: 'uid-b',
        targetId: 'review-1',
        isReply: true,
        draft: const ReviewDraft(
          draftId: id,
          replyText: 'b',
          idempotencyKey: 'key-b',
        ),
      );
      final a = await drafts.load(
        ownerUid: 'uid-a',
        targetId: 'review-1',
        isReply: true,
      );
      final b = await drafts.load(
        ownerUid: 'uid-b',
        targetId: 'review-1',
        isReply: true,
      );
      expect(a?.idempotencyKey, 'key-a');
      expect(a?.firstAttemptAt, time);
      expect(a?.replyText, 'a');
      expect(b?.idempotencyKey, 'key-b');
      expect(b?.firstAttemptAt, isNull);
      expect(
        await drafts.load(
          ownerUid: 'uid-c',
          targetId: 'review-1',
          isReply: true,
        ),
        isNull,
      );
      await drafts.delete(ownerUid: 'uid-a', draftId: id);
      expect(
        await drafts.load(
          ownerUid: 'uid-a',
          targetId: 'review-1',
          isReply: true,
        ),
        isNull,
      );
      expect(
        (await drafts.load(
          ownerUid: 'uid-b',
          targetId: 'review-1',
          isReply: true,
        ))?.idempotencyKey,
        'key-b',
      );
      // Rows written before timestamp support must not be assumed unsent.
      await storage.upsertDraft(
        ownerUid: 'uid-a',
        draftId: id,
        featureType: 'reviews',
        operationType: 'providerReply',
        targetId: 'review-1',
        payload: {'replyText': 'legacy', 'idempotencyKey': 'legacy-key'},
        createdAt: time,
        updatedAt: time,
      );
      expect(
        (await drafts.load(
          ownerUid: 'uid-a',
          targetId: 'review-1',
          isReply: true,
        ))?.firstAttemptAt,
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
    });

    test(
      'creates all Architecture 22 logical tables and query indexes',
      () async {
        final tableRows = await database
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
            .get();
        final tableNames = tableRows
            .map((row) => row.read<String>('name'))
            .toSet();

        expect(
          tableNames,
          containsAll({
            'cached_provider_summaries',
            'cached_search_pages',
            'cached_provider_details',
            'cached_provider_reviews',
            'cached_bookings',
            'cached_account_profile',
            'cache_metadata',
            'drafts',
            'draft_media',
            'sync_metadata',
          }),
        );

        final indexRows = await database
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
            .get();
        final indexNames = indexRows
            .map((row) => row.read<String>('name'))
            .toSet();
        expect(
          indexNames,
          containsAll({
            'cached_provider_summaries_owner_category_governorate',
            'cached_provider_reviews_owner_provider',
            'cached_bookings_owner_status_updated',
            'cache_metadata_expires_at',
            'drafts_owner_state_updated',
            'draft_media_owner_draft',
          }),
        );
      },
    );

    test('isolates drafts and cache metadata by Firebase owner UID', () async {
      final now = DateTime.utc(2026, 12, 14, 8);
      for (final owner in ['firebase-uid-a', 'firebase-uid-b']) {
        await storage.upsertDraft(
          ownerUid: owner,
          draftId: 'draft-$owner',
          featureType: 'booking',
          operationType: 'create',
          payload: {'note': owner},
          createdAt: now,
          updatedAt: now,
        );
        await storage.upsertCacheMetadata(
          ownerUid: owner,
          cacheKey: 'home',
          dataType: 'provider-search',
          fetchedAt: now,
          expiresAt: now.add(const Duration(minutes: 15)),
        );
      }

      expect(await storage.getDraftsForOwner('firebase-uid-a'), hasLength(1));
      expect(await storage.getDraftsForOwner('firebase-uid-b'), hasLength(1));
      expect(
        await storage.getDraftsForOwner('firebase-uid-a'),
        everyElement(
          isA<DraftEntry>().having(
            (draft) => draft.ownerUid,
            'ownerUid',
            'firebase-uid-a',
          ),
        ),
      );
      expect(
        await storage.getCacheMetadata(
          ownerUid: 'firebase-uid-a',
          cacheKey: 'home',
        ),
        isNotNull,
      );
      expect(
        await storage.getCacheMetadata(
          ownerUid: 'firebase-uid-c',
          cacheKey: 'home',
        ),
        isNull,
      );
    });

    test(
      'persists chat drafts by owner and booking, then clears them',
      () async {
        const ownerUid = 'firebase-uid-a';
        const bookingId = 'booking-1';
        const draft = ChatDraft(
          draftId: 'chat-draft-1',
          text: 'سأكون متاحًا في الموعد.',
          idempotencyKey: 'send-key-1',
        );
        final chatDrafts = EncryptedChatDraftPersistence(storage);

        await chatDrafts.save(
          ownerUid: ownerUid,
          bookingId: bookingId,
          draft: draft,
        );

        final loaded = await chatDrafts.load(
          ownerUid: ownerUid,
          bookingId: bookingId,
        );
        expect(loaded?.draftId, draft.draftId);
        expect(loaded?.text, draft.text);
        expect(loaded?.idempotencyKey, draft.idempotencyKey);
        expect(
          await chatDrafts.load(
            ownerUid: 'firebase-uid-b',
            bookingId: bookingId,
          ),
          isNull,
        );
        expect(
          await chatDrafts.load(ownerUid: ownerUid, bookingId: 'booking-2'),
          isNull,
        );

        await chatDrafts.delete(ownerUid: ownerUid, draftId: draft.draftId);
        expect(
          await chatDrafts.load(ownerUid: ownerUid, bookingId: bookingId),
          isNull,
        );
      },
    );

    test('rejects credential fields from persisted draft payloads', () async {
      final now = DateTime.utc(2026, 12, 14, 8);

      expect(
        () => storage.upsertDraft(
          ownerUid: 'firebase-uid-a',
          draftId: 'unsafe-draft',
          featureType: 'booking',
          operationType: 'create',
          payload: {
            'details': {'refresh_token': 'must-not-persist'},
          },
          createdAt: now,
          updatedAt: now,
        ),
        throwsArgumentError,
      );
    });

    test(
      'encrypts draft media, binds it to owner and detects tampering',
      () async {
        final now = DateTime.utc(2026, 12, 14, 8);
        const ownerUid = 'firebase-uid-a';
        const draftId = 'draft-a';
        const mediaId = 'media-a';
        final clearBytes = Uint8List.fromList(
          List<int>.generate(64, (index) => 65 + index % 26),
        );
        await storage.upsertDraft(
          ownerUid: ownerUid,
          draftId: draftId,
          featureType: 'booking',
          operationType: 'create',
          payload: {'note': 'private draft text'},
          createdAt: now,
          updatedAt: now,
        );
        await storage.saveDraftMedia(
          ownerUid: ownerUid,
          draftId: draftId,
          mediaId: mediaId,
          bytes: clearBytes,
          mimeType: 'image/jpeg',
          createdAt: now,
        );

        final metadata = await (database.select(
          database.draftMediaEntries,
        )..where((row) => row.ownerUid.equals(ownerUid))).getSingle();
        final encryptedFile = File(
          p.join(
            supportDirectory.path,
            'draft_media',
            metadata.encryptedFileName,
          ),
        );
        final encryptedBytes = await encryptedFile.readAsBytes();
        expect(encryptedBytes, isNot(containsAll(clearBytes)));
        expect(
          await storage.readDraftMedia(ownerUid: ownerUid, mediaId: mediaId),
          orderedEquals(clearBytes),
        );
        expect(
          await storage.readDraftMedia(
            ownerUid: 'firebase-uid-b',
            mediaId: mediaId,
          ),
          isNull,
        );

        encryptedBytes[encryptedBytes.length - 1] ^= 0xff;
        await encryptedFile.writeAsBytes(encryptedBytes, flush: true);
        await expectLater(
          storage.readDraftMedia(ownerUid: ownerUid, mediaId: mediaId),
          throwsA(isA<FormatException>()),
        );
      },
    );

    test('does not save media to a draft owned by another UID', () async {
      final now = DateTime.utc(2026, 12, 14, 8);
      await storage.upsertDraft(
        ownerUid: 'firebase-uid-a',
        draftId: 'shared-draft-id',
        featureType: 'booking',
        operationType: 'create',
        payload: const {},
        createdAt: now,
        updatedAt: now,
      );

      await expectLater(
        storage.saveDraftMedia(
          ownerUid: 'firebase-uid-b',
          draftId: 'shared-draft-id',
          mediaId: 'media-b',
          bytes: Uint8List.fromList([1, 2, 3]),
          mimeType: 'image/jpeg',
          createdAt: now,
        ),
        throwsStateError,
      );
    });

    test(
      'marks a cache stale at its expiry boundary without deleting it',
      () async {
        final fetchedAt = DateTime.utc(2026, 12, 14, 8);
        final expiresAt = fetchedAt.add(const Duration(minutes: 15));
        await storage.upsertCacheMetadata(
          ownerUid: 'firebase-uid-a',
          cacheKey: 'home',
          dataType: 'provider-search',
          fetchedAt: fetchedAt,
          expiresAt: expiresAt,
        );

        final entry = await storage.getCacheMetadata(
          ownerUid: 'firebase-uid-a',
          cacheKey: 'home',
        );
        expect(entry, isNotNull);
        expect(storage.isCacheExpired(entry!, now: expiresAt), isTrue);
        expect(
          storage.isCacheExpired(
            entry,
            now: expiresAt.subtract(const Duration(microseconds: 1)),
          ),
          isFalse,
        );
        expect(
          await storage.getCacheMetadata(
            ownerUid: 'firebase-uid-a',
            cacheKey: 'home',
          ),
          isNotNull,
        );
      },
    );
  });

  group('SQLCipher persistence and migrations', () {
    late Directory supportDirectory;
    const encryptionKey =
        '00112233445566778899aabbccddeeff'
        '00112233445566778899aabbccddeeff';

    setUp(() async {
      supportDirectory = await Directory.systemTemp.createTemp(
        'alkhedma-cipher-',
      );
      final secureStorage = _InMemorySecureStorage();
      await secureStorage.write(
        key: 'fe_alkhedma_drift_sqlcipher_key_v1',
        value: encryptionKey,
      );
    });

    tearDown(() async {
      if (await supportDirectory.exists()) {
        await supportDirectory.delete(recursive: true);
      }
    });

    test(
      'stores an encrypted database and reopens it with the same key',
      () async {
        final database = AppDatabase(
          AppDatabase.openEncryptedConnection(
            databaseDirectory: supportDirectory,
            encryptionKey: encryptionKey,
          ),
        );
        await database.select(database.cacheMetadataEntries).get();
        await database.close();

        final databaseFile = File(
          p.join(supportDirectory.path, 'fe_alkhedma_offline.db'),
        );
        final bytes = await databaseFile.readAsBytes();
        expect(
          bytes.take(15),
          isNot(orderedEquals('SQLite format 3'.codeUnits)),
        );

        final reopened = AppDatabase(
          AppDatabase.openEncryptedConnection(
            databaseDirectory: supportDirectory,
            encryptionKey: encryptionKey,
          ),
        );
        expect(
          await reopened.select(reopened.cacheMetadataEntries).get(),
          isEmpty,
        );
        await reopened.close();
      },
    );

    test('wrong key fails closed without falling back to plaintext', () async {
      final database = AppDatabase(
        AppDatabase.openEncryptedConnection(
          databaseDirectory: supportDirectory,
          encryptionKey: encryptionKey,
        ),
      );
      await database.select(database.draftEntries).get();
      await database.close();

      final wrongKeyDatabase = AppDatabase(
        AppDatabase.openEncryptedConnection(
          databaseDirectory: supportDirectory,
          encryptionKey:
              'ffeeddccbbaa99887766554433221100'
              'ffeeddccbbaa99887766554433221100',
        ),
      );
      await expectLater(
        wrongKeyDatabase.select(wrongKeyDatabase.draftEntries).get(),
        throwsA(anything),
      );
      await wrongKeyDatabase.close();
    });

    test(
      'upgrades an existing version-zero encrypted database to schema v1',
      () async {
        final file = File(
          p.join(supportDirectory.path, 'fe_alkhedma_offline.db'),
        );
        final rawDatabase = sqlite.sqlite3.open(file.path);
        rawDatabase.execute("PRAGMA key = '$encryptionKey';");
        expect(rawDatabase.select('PRAGMA cipher_version;'), isNotEmpty);
        rawDatabase.execute(
          'CREATE TABLE legacy_marker (id INTEGER PRIMARY KEY);',
        );
        rawDatabase.execute('PRAGMA user_version = 0;');
        rawDatabase.close();

        final database = AppDatabase(
          AppDatabase.openEncryptedConnection(
            databaseDirectory: supportDirectory,
            encryptionKey: encryptionKey,
          ),
        );
        final rows = await database
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
            .get();
        final names = rows.map((row) => row.read<String>('name')).toSet();
        expect(names, contains('legacy_marker'));
        expect(names, contains('drafts'));
        expect(names, contains('sync_metadata'));
        await database.close();
      },
    );

    test(
      'does not create a replacement key when a database already exists',
      () async {
        final file = File(
          p.join(supportDirectory.path, 'fe_alkhedma_offline.db'),
        );
        await file.writeAsBytes([0x00, 0x01, 0x02]);
        final managerWithoutKey = DatabaseKeyManager(
          secureStorage: _InMemorySecureStorage(),
        );

        await expectLater(
          EncryptedStorageService.open(
            databaseDirectory: supportDirectory,
            keyManager: managerWithoutKey,
          ),
          throwsA(
            isA<DatabaseKeyException>().having(
              (error) => error.code,
              'code',
              'MISSING_ENCRYPTION_KEY',
            ),
          ),
        );
      },
    );
  });
}

class _InMemorySecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}
