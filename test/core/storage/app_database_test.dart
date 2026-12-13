import 'package:drift/native.dart';
import 'package:fe_alkhedma/core/storage/storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DatabaseKeyManager', () {
    test('requireExistingKey throws MISSING_ENCRYPTION_KEY when empty', () async {
      final manager = DatabaseKeyManager(
        secureStorage: _InMemorySecureStorage(),
      );

      expect(
        () => manager.requireExistingKey(),
        throwsA(
          isA<DatabaseKeyException>().having(
            (e) => e.code,
            'code',
            'MISSING_ENCRYPTION_KEY',
          ),
        ),
      );
    });

    test('getOrCreateKey creates and reuses a valid 256-bit hex key', () async {
      final storage = _InMemorySecureStorage();
      final manager = DatabaseKeyManager(secureStorage: storage);

      final firstKey = await manager.getOrCreateKey();
      final secondKey = await manager.getOrCreateKey();

      expect(firstKey.length, 64);
      expect(secondKey, firstKey);
    });
  });

  group('AppDatabase and EncryptedStorageService', () {
    late AppDatabase db;
    late EncryptedStorageService service;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      service = EncryptedStorageService(
        database: db,
        keyManager: DatabaseKeyManager(secureStorage: _InMemorySecureStorage()),
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('isolates drafts per account and clears only target account data', () async {
      final now = DateTime.utc(2026, 12, 12, 20, 0);

      await service.upsertDraft(
        accountId: 'acc_1',
        draftId: 'draft_1',
        draftType: 'booking',
        payload: {'note': 'account 1 draft'},
        updatedAt: now,
      );
      await service.upsertDraft(
        accountId: 'acc_2',
        draftId: 'draft_2',
        draftType: 'booking',
        payload: {'note': 'account 2 draft'},
        updatedAt: now,
      );

      final acc1DraftsBefore = await service.getDraftsForAccount('acc_1');
      final acc2DraftsBefore = await service.getDraftsForAccount('acc_2');
      expect(acc1DraftsBefore.length, 1);
      expect(acc2DraftsBefore.length, 1);

      await db.clearAccountScopedData('acc_1');

      final acc1DraftsAfter = await service.getDraftsForAccount('acc_1');
      final acc2DraftsAfter = await service.getDraftsForAccount('acc_2');
      expect(acc1DraftsAfter, isEmpty);
      expect(acc2DraftsAfter.length, 1);
    });

    test('evaluates cache expiration accurately', () async {
      final fetched = DateTime.utc(2026, 12, 12, 18, 0);
      final expiredAt = DateTime.utc(2026, 12, 12, 19, 0);

      await service.upsertCacheMetadata(
        cacheKey: 'providers_home',
        fetchedAt: fetched,
        expiresAt: expiredAt,
      );

      final entry = await service.getCacheMetadata(cacheKey: 'providers_home');
      expect(entry, isNotNull);
      expect(
        service.isCacheExpired(entry!, now: DateTime.utc(2026, 12, 12, 19, 1)),
        isTrue,
      );
      expect(
        service.isCacheExpired(entry, now: DateTime.utc(2026, 12, 12, 18, 30)),
        isFalse,
      );
    });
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
  }) async =>
      _store[key];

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
