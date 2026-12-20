import 'dart:async';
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

  test('concurrent searches keep separate pagination cursors', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final cairoCompleter = Completer<DiscoverySearchPage>();
    final alexCompleter = Completer<DiscoverySearchPage>();
    final remote = FakeDiscoveryRepository(
      onSearch:
          ({
            required governorateId,
            serviceCategoryId,
            name,
            required sortBy,
            cursor,
            required limit,
            required forceRefresh,
          }) => governorateId == 'gov-cairo'
          ? cairoCompleter.future
          : alexCompleter.future,
    );
    final repo = buildRepository(remote, now: now);

    final cairoFuture = repo.searchProviders(governorateId: 'gov-cairo');
    final alexFuture = repo.searchProviders(governorateId: 'gov-alexandria');

    alexCompleter.complete(
      DiscoverySearchPage(
        items: [testCard(id: 'alex-1')],
        nextCursor: 'cursor-alex',
        hasMore: true,
      ),
    );
    cairoCompleter.complete(
      DiscoverySearchPage(
        items: [testCard(id: 'cairo-1')],
        nextCursor: 'cursor-cairo',
        hasMore: true,
      ),
    );

    final results = await Future.wait([cairoFuture, alexFuture]);
    expect(results[0].nextCursor, 'cursor-cairo');
    expect(results[0].hasMore, isTrue);
    expect(results[1].nextCursor, 'cursor-alex');
    expect(results[1].hasMore, isTrue);
  });

  test('deduplicated concurrent searches share pagination cursor', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final completer = Completer<DiscoverySearchPage>();
    final remote = FakeDiscoveryRepository(
      onSearch:
          ({
            required governorateId,
            serviceCategoryId,
            name,
            required sortBy,
            cursor,
            required limit,
            required forceRefresh,
          }) => completer.future,
    );
    final repo = buildRepository(remote, now: now);

    final firstFuture = repo.searchProviders(governorateId: 'gov-cairo');
    final secondFuture = repo.searchProviders(governorateId: 'gov-cairo');
    completer.complete(
      DiscoverySearchPage(
        items: [testCard()],
        nextCursor: 'cursor-shared',
        hasMore: true,
      ),
    );

    final results = await Future.wait([firstFuture, secondFuture]);
    expect(remote.searchCalls, hasLength(1));
    expect(results[0].nextCursor, 'cursor-shared');
    expect(results[1].nextCursor, 'cursor-shared');
    expect(results[1].hasMore, isTrue);
  });

  test('fresh cached first page retains session pagination cursor', () async {
    var now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      searchPages: [
        DiscoverySearchPage(
          items: [testCard()],
          nextCursor: 'cursor-2',
          hasMore: true,
        ),
      ],
    );
    final coordinator = CacheRefreshCoordinator(
      storage: storage,
      clock: () => now,
    );
    final repo = CachedDiscoveryRepository(
      remote: remote,
      coordinator: coordinator,
      store: EncryptedDiscoveryCacheStore(Future.value(storage)),
      ownerUid: 'owner-a',
    );
    final first = await repo.searchProviders(governorateId: 'gov-cairo');
    expect(first.hasMore, isTrue);
    expect(first.nextCursor, 'cursor-2');

    now = now.add(const Duration(minutes: 5));
    final cached = await repo.searchProviders(governorateId: 'gov-cairo');
    expect(remote.searchCalls, hasLength(1));
    expect(cached.isStale, isFalse);
    expect(cached.hasMore, isTrue);
    expect(cached.nextCursor, 'cursor-2');
  });

  test(
    'non-ApiException remote error with no cache calls remote once',
    () async {
      final now = DateTime.utc(2026, 12, 20, 6);
      final remote = FakeDiscoveryRepository(
        searchError: StateError('offline'),
      );
      final repo = buildRepository(remote, now: now);

      await expectLater(
        repo.searchProviders(governorateId: 'gov-cairo'),
        throwsA(isA<StateError>()),
      );
      expect(remote.searchCalls, hasLength(1));
    },
  );

  test(
    'fresh full cached page after restart recovers pagination online',
    () async {
      final now = DateTime.utc(2026, 12, 20, 6);
      final remote = FakeDiscoveryRepository(
        searchPages: [
          DiscoverySearchPage(
            items: [testCard()],
            nextCursor: 'cursor-2',
            hasMore: true,
          ),
          DiscoverySearchPage(
            items: [testCard()],
            nextCursor: 'cursor-2',
            hasMore: true,
          ),
        ],
      );
      final first = await buildRepository(
        remote,
        now: now,
      ).searchProviders(governorateId: 'gov-cairo', limit: 1);
      expect(first.hasMore, isTrue);

      // New repository instance = app restart: session paging metadata is
      // gone but the cached page is still fresh within the TTL.
      final restarted = await buildRepository(
        remote,
        now: now.add(const Duration(minutes: 5)),
      ).searchProviders(governorateId: 'gov-cairo', limit: 1);
      expect(restarted.hasMore, isTrue);
      expect(restarted.nextCursor, 'cursor-2');
      expect(remote.searchCalls, hasLength(2));
    },
  );

  test('empty reviews list is cached and reused within TTL', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      reviewsPages: [const DiscoveryReviewsPage(items: [], hasMore: false)],
    );
    final first = await buildRepository(
      remote,
      now: now,
    ).listProviderReviews(providerId: 'provider-empty');
    expect(first.items, isEmpty);
    expect(remote.reviewsCallCount, 1);

    final secondRemote = FakeDiscoveryRepository(
      reviewsError: StateError('should not call'),
    );
    final second = await buildRepository(
      secondRemote,
      now: now.add(const Duration(minutes: 10)),
    ).listProviderReviews(providerId: 'provider-empty');
    expect(second.items, isEmpty);
    expect(second.isStale, isFalse);
    expect(secondRemote.reviewsCallCount, 0);
  });
  test('recovered pagination is not refetched on repeated search', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      searchPages: [
        DiscoverySearchPage(
          items: [testCard()],
          nextCursor: 'cursor-2',
          hasMore: true,
        ),
        DiscoverySearchPage(
          items: [testCard()],
          nextCursor: 'cursor-2',
          hasMore: true,
        ),
      ],
    );
    await buildRepository(
      remote,
      now: now,
    ).searchProviders(governorateId: 'gov-cairo', limit: 1);

    // Restart: first search recovers the cursor online exactly once;
    // repeating it within the TTL must serve cache + recovered paging.
    final restarted = buildRepository(
      remote,
      now: now.add(const Duration(minutes: 5)),
    );
    final recovered = await restarted.searchProviders(
      governorateId: 'gov-cairo',
      limit: 1,
    );
    expect(recovered.nextCursor, 'cursor-2');
    expect(remote.searchCalls, hasLength(2));

    final repeated = await restarted.searchProviders(
      governorateId: 'gov-cairo',
      limit: 1,
    );
    expect(repeated.hasMore, isTrue);
    expect(repeated.nextCursor, 'cursor-2');
    expect(remote.searchCalls, hasLength(2));
  });

  test('full last page from network is not fetched twice', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    final page = await buildRepository(
      remote,
      now: now,
    ).searchProviders(governorateId: 'gov-cairo', limit: 1);
    expect(page.hasMore, isFalse);
    expect(page.nextCursor, isNull);
    expect(remote.searchCalls, hasLength(1));
  });

  test('full last cached page recovers once, then serves cache', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    await buildRepository(
      remote,
      now: now,
    ).searchProviders(governorateId: 'gov-cairo', limit: 1);

    final restarted = buildRepository(
      remote,
      now: now.add(const Duration(minutes: 5)),
    );
    final recovered = await restarted.searchProviders(
      governorateId: 'gov-cairo',
      limit: 1,
    );
    expect(recovered.hasMore, isFalse);
    expect(remote.searchCalls, hasLength(2));

    final repeated = await restarted.searchProviders(
      governorateId: 'gov-cairo',
      limit: 1,
    );
    expect(repeated.hasMore, isFalse);
    expect(remote.searchCalls, hasLength(2));
  });

  test('reviews recovery is not refetched on repeated list', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      reviewsPages: [
        DiscoveryReviewsPage(
          items: [testReview()],
          nextCursor: 'reviews-2',
          hasMore: true,
        ),
        DiscoveryReviewsPage(
          items: [testReview()],
          nextCursor: 'reviews-2',
          hasMore: true,
        ),
      ],
    );
    await buildRepository(
      remote,
      now: now,
    ).listProviderReviews(providerId: 'provider-1', limit: 1);

    final restarted = buildRepository(
      remote,
      now: now.add(const Duration(minutes: 5)),
    );
    final recovered = await restarted.listProviderReviews(
      providerId: 'provider-1',
      limit: 1,
    );
    expect(recovered.nextCursor, 'reviews-2');
    expect(remote.reviewsCallCount, 2);

    final repeated = await restarted.listProviderReviews(
      providerId: 'provider-1',
      limit: 1,
    );
    expect(repeated.hasMore, isTrue);
    expect(repeated.nextCursor, 'reviews-2');
    expect(remote.reviewsCallCount, 2);
  });

  test('full last reviews page from network fetched once', () async {
    final now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      reviewsPages: [
        DiscoveryReviewsPage(items: [testReview()], hasMore: false),
      ],
    );
    final page = await buildRepository(
      remote,
      now: now,
    ).listProviderReviews(providerId: 'provider-1', limit: 1);
    expect(page.hasMore, isFalse);
    expect(remote.reviewsCallCount, 1);
  });
  test('same-session full last page repeat serves cache', () async {
    var now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    final repo = CachedDiscoveryRepository(
      remote: remote,
      coordinator: CacheRefreshCoordinator(storage: storage, clock: () => now),
      store: EncryptedDiscoveryCacheStore(Future.value(storage)),
      ownerUid: 'owner-a',
    );
    await repo.searchProviders(governorateId: 'gov-cairo', limit: 1);
    now = now.add(const Duration(minutes: 5));
    final repeated = await repo.searchProviders(
      governorateId: 'gov-cairo',
      limit: 1,
    );
    expect(repeated.hasMore, isFalse);
    expect(remote.searchCalls, hasLength(1));
  });

  test('same-session full last reviews page repeat serves cache', () async {
    var now = DateTime.utc(2026, 12, 20, 6);
    final remote = FakeDiscoveryRepository(
      reviewsPages: [
        DiscoveryReviewsPage(items: [testReview()], hasMore: false),
      ],
    );
    final repo = CachedDiscoveryRepository(
      remote: remote,
      coordinator: CacheRefreshCoordinator(storage: storage, clock: () => now),
      store: EncryptedDiscoveryCacheStore(Future.value(storage)),
      ownerUid: 'owner-a',
    );
    await repo.listProviderReviews(providerId: 'provider-1', limit: 1);
    now = now.add(const Duration(minutes: 5));
    final repeated = await repo.listProviderReviews(
      providerId: 'provider-1',
      limit: 1,
    );
    expect(repeated.hasMore, isFalse);
    expect(remote.reviewsCallCount, 1);
  });
}
