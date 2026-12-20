import 'dart:io';

import 'package:drift/native.dart';
import 'package:fe_alkhedma/core/storage/app_database.dart';
import 'package:fe_alkhedma/core/storage/cache_refresh_coordinator.dart';
import 'package:fe_alkhedma/core/storage/database_key_manager.dart';
import 'package:fe_alkhedma/core/storage/encrypted_storage_service.dart';
import 'package:fe_alkhedma/features/discovery/data/cached_discovery_repository.dart';
import 'package:fe_alkhedma/features/discovery/data/discovery_cache_store.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_models.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'discovery_test_fakes.dart';

class _MemorySecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _values[key];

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
      _values.remove(key);
    } else {
      _values[key] = value;
    }
  }
}

void main() {
  late Directory supportDirectory;
  late AppDatabase database;
  late EncryptedStorageService storage;

  setUp(() async {
    supportDirectory = await Directory.systemTemp.createTemp('discovery-');
    database = AppDatabase(NativeDatabase.memory());
    storage = EncryptedStorageService(
      database: database,
      keyManager: DatabaseKeyManager(secureStorage: _MemorySecureStorage()),
      supportDirectory: supportDirectory,
    );
  });

  tearDown(() async {
    await database.close();
    await supportDirectory.delete(recursive: true);
  });

  CachedDiscoveryRepository buildRepository(
    DiscoveryRepository remote, {
    required DateTime now,
  }) => CachedDiscoveryRepository(
    remote: remote,
    coordinator: CacheRefreshCoordinator(storage: storage, clock: () => now),
    store: EncryptedDiscoveryCacheStore(Future.value(storage)),
    ownerUid: 'owner-a',
  );

  test('fresh cached search page is served without network', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    final first = await buildRepository(
      remote,
      now: now,
    ).searchProviders(governorateId: 'gov-cairo');
    expect(first.items.single.providerId, 'provider-1');
    expect(first.isStale, isFalse);

    final failingRemote = FakeDiscoveryRepository(
      searchError: StateError('offline'),
    );
    final second = await buildRepository(
      failingRemote,
      now: now.add(const Duration(minutes: 5)),
    ).searchProviders(governorateId: 'gov-cairo');
    expect(second.items.single.providerName, 'أحمد محمد');
    expect(second.isStale, isFalse);
    expect(failingRemote.searchCalls, isEmpty);
  });

  test('stale cached page is shown when refresh fails offline', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    await buildRepository(
      remote,
      now: now,
    ).searchProviders(governorateId: 'gov-cairo');

    final failingRemote = FakeDiscoveryRepository(
      searchError: StateError('offline'),
    );
    final stale = await buildRepository(
      failingRemote,
      now: now.add(const Duration(minutes: 20)),
    ).searchProviders(governorateId: 'gov-cairo');
    expect(stale.items.single.providerId, 'provider-1');
    expect(stale.isStale, isTrue);
    expect(stale.lastSyncedAt, now);
  });

  test('details and reviews round-trip through cache tables', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      reviewsPages: [
        DiscoveryReviewsPage(items: [testReview()], hasMore: false),
      ],
    );
    final repository = buildRepository(remote, now: now);
    final details = await repository.getProviderDetails('provider-1');
    expect(details.details.bio, contains('سباكة'));
    final reviews = await repository.listProviderReviews(
      providerId: 'provider-1',
    );
    expect(reviews.items.single.reply!.text, 'شكرًا لثقتك.');

    final failingRemote = FakeDiscoveryRepository(
      detailsError: StateError('offline'),
      reviewsError: StateError('offline'),
    );
    final staleRepository = buildRepository(
      failingRemote,
      now: now.add(const Duration(minutes: 45)),
    );
    final staleDetails = await staleRepository.getProviderDetails('provider-1');
    expect(staleDetails.isStale, isTrue);
    expect(staleDetails.details.providerName, 'أحمد محمد');
    final staleReviews = await staleRepository.listProviderReviews(
      providerId: 'provider-1',
    );
    expect(staleReviews.isStale, isTrue);
    expect(staleReviews.items.single.rating, 5);
  });

  test('cache is account-scoped by owner uid', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    await buildRepository(
      remote,
      now: now,
    ).searchProviders(governorateId: 'gov-cairo');

    final otherOwner = CachedDiscoveryRepository(
      remote: FakeDiscoveryRepository(
        searchPages: [const DiscoverySearchPage(items: [], hasMore: false)],
      ),
      coordinator: CacheRefreshCoordinator(storage: storage, clock: () => now),
      store: EncryptedDiscoveryCacheStore(Future.value(storage)),
      ownerUid: 'owner-b',
    );
    final page = await otherOwner.searchProviders(governorateId: 'gov-cairo');
    expect(page.items, isEmpty);
  });
}
