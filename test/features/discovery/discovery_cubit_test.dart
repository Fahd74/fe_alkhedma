import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/features/discovery/application/discovery_cubit.dart';
import 'package:fe_alkhedma/features/discovery/application/provider_details_cubit.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_models.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_repository.dart';
import 'package:fe_alkhedma/features/discovery/presentation/provider_card.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'discovery_test_fakes.dart';

void main() {
  group('DiscoveryCubit', () {
    test('preselects governorate from default address and searches', () async {
      final repository = FakeDiscoveryRepository(
        defaultAddress: const CustomerDefaultAddress(
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Example',
          buildingNumber: '12',
        ),
        searchPages: [
          DiscoverySearchPage(items: [testCard()], hasMore: false),
        ],
      );
      final cubit = DiscoveryCubit(repository);
      await cubit.initialize();
      expect(cubit.state.governorateId, 'gov-cairo');
      expect(cubit.state.status, DiscoveryStatus.populated);
      expect(repository.searchCalls.single.governorateId, 'gov-cairo');
      await cubit.close();
    });

    test('no default address requires manual governorate, no search', () async {
      final repository = FakeDiscoveryRepository();
      final cubit = DiscoveryCubit(repository);
      await cubit.initialize();
      expect(cubit.state.status, DiscoveryStatus.needsGovernorate);
      expect(repository.searchCalls, isEmpty);
      await cubit.close();
    });

    test('filter combination and sort are sent together (AND)', () async {
      final repository = FakeDiscoveryRepository(
        defaultAddress: const CustomerDefaultAddress(
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Example',
          buildingNumber: '12',
        ),
        searchPages: [
          const DiscoverySearchPage(items: [], hasMore: false),
          const DiscoverySearchPage(items: [], hasMore: false),
          const DiscoverySearchPage(items: [], hasMore: false),
        ],
      );
      final cubit = DiscoveryCubit(repository);
      await cubit.initialize();
      await cubit.selectCategory('cat-plumbing');
      await cubit.changeSort(DiscoverySort.startingPrice);
      final last = repository.searchCalls.last;
      expect(last.governorateId, 'gov-cairo');
      expect(last.categoryId, 'cat-plumbing');
      expect(last.sortBy, DiscoverySort.startingPrice);
      expect(cubit.state.status, DiscoveryStatus.empty);
      await cubit.close();
    });

    test('pagination appends without duplicates and ends', () async {
      final repository = FakeDiscoveryRepository(
        defaultAddress: const CustomerDefaultAddress(
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Example',
          buildingNumber: '12',
        ),
        searchPages: [
          DiscoverySearchPage(
            items: [
              testCard(id: 'p1'),
              testCard(id: 'p2'),
            ],
            nextCursor: 'cursor-2',
            hasMore: true,
          ),
          DiscoverySearchPage(
            items: [
              testCard(id: 'p2'),
              testCard(id: 'p3'),
            ],
            hasMore: false,
          ),
        ],
      );
      final cubit = DiscoveryCubit(repository);
      await cubit.initialize();
      await cubit.loadMore();
      expect(cubit.state.items.map((item) => item.providerId), [
        'p1',
        'p2',
        'p3',
      ]);
      expect(cubit.state.hasMore, isFalse);
      expect(repository.searchCalls.last.cursor, 'cursor-2');
      await cubit.close();
    });

    test('search failure shows Arabic error state', () async {
      final repository = FakeDiscoveryRepository(
        defaultAddress: const CustomerDefaultAddress(
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Example',
          buildingNumber: '12',
        ),
        searchError: const ApiException(
          message: 'raw',
          code: 'NETWORK_ERROR',
          isNetworkError: true,
        ),
      );
      final cubit = DiscoveryCubit(repository);
      await cubit.initialize();
      expect(cubit.state.status, DiscoveryStatus.error);
      expect(cubit.state.errorMessage, contains('الشبكة'));
      await cubit.close();
    });

    test('stale page is marked with last sync time', () async {
      final syncedAt = DateTime.utc(2026, 12, 20, 5);
      final repository = FakeDiscoveryRepository(
        defaultAddress: const CustomerDefaultAddress(
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Example',
          buildingNumber: '12',
        ),
        searchPages: [
          DiscoverySearchPage(
            items: [testCard()],
            hasMore: false,
            isStale: true,
            lastSyncedAt: syncedAt,
          ),
        ],
      );
      final cubit = DiscoveryCubit(repository);
      await cubit.initialize();
      expect(cubit.state.isStale, isTrue);
      expect(cubit.state.lastSyncedAt, syncedAt);
      await cubit.close();
    });

    test('loadMore does not auto-retry until explicit retry', () async {
      var calls = 0;
      final repository = FakeDiscoveryRepository(
        defaultAddress: const CustomerDefaultAddress(
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Example',
          buildingNumber: '12',
        ),
        onSearch:
            ({
              required governorateId,
              serviceCategoryId,
              name,
              required sortBy,
              cursor,
              required limit,
              required forceRefresh,
            }) async {
              calls++;
              if (cursor == null) {
                return DiscoverySearchPage(
                  items: [testCard(id: 'p1')],
                  nextCursor: 'cursor-2',
                  hasMore: true,
                );
              }
              if (calls == 2) {
                throw const ApiException(
                  message: 'raw',
                  code: 'NETWORK_ERROR',
                  isNetworkError: true,
                );
              }
              return DiscoverySearchPage(
                items: [testCard(id: 'p2')],
                hasMore: false,
              );
            },
      );
      final cubit = DiscoveryCubit(repository);
      await cubit.initialize();
      await cubit.loadMore();
      expect(cubit.state.loadMoreError, isNotNull);
      expect(calls, 2);

      // Scroll-triggered call must not auto-retry while loadMoreError is set.
      await cubit.loadMore();
      expect(calls, 2);

      // Explicit retry clears the error and appends results.
      await cubit.loadMore(isRetry: true);
      expect(calls, 3);
      expect(cubit.state.loadMoreError, isNull);
      expect(cubit.state.items.map((item) => item.providerId), ['p1', 'p2']);
      await cubit.close();
    });

    test('search clears stale lastSyncedAt when next page has null', () async {
      final syncedAt = DateTime.utc(2026, 12, 20, 5);
      final repository = FakeDiscoveryRepository(
        defaultAddress: const CustomerDefaultAddress(
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Example',
          buildingNumber: '12',
        ),
        searchPages: [
          DiscoverySearchPage(
            items: [testCard()],
            hasMore: false,
            isStale: true,
            lastSyncedAt: syncedAt,
          ),
          DiscoverySearchPage(items: [testCard()], hasMore: false),
        ],
      );
      final cubit = DiscoveryCubit(repository);
      await cubit.initialize();
      expect(cubit.state.lastSyncedAt, syncedAt);

      await cubit.refresh();
      expect(cubit.state.isStale, isFalse);
      expect(cubit.state.lastSyncedAt, isNull);
      await cubit.close();
    });
  });

  group('formatYearsOfExperience', () {
    test('uses correct Arabic plural grammar', () {
      expect(formatYearsOfExperience(0), contains('أقل من سنة'));
      expect(formatYearsOfExperience(1), contains('سنة واحدة'));
      expect(formatYearsOfExperience(2), contains('سنتين'));
      expect(formatYearsOfExperience(5), contains('5 سنوات'));
      expect(formatYearsOfExperience(11), contains('11 سنة'));
      expect(formatYearsOfExperience(15), contains('15 سنة'));
    });
  });

  test('manual governorate during initialize is not overwritten', () async {
    final addressCompleter = Completer<CustomerDefaultAddress?>();
    final repository = FakeDiscoveryRepository(
      onLoadDefaultAddress: () => addressCompleter.future,
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    final cubit = DiscoveryCubit(repository);
    final initializeFuture = cubit.initialize();
    await cubit.selectGovernorate('gov-alexandria');
    addressCompleter.complete(
      const CustomerDefaultAddress(
        governorateId: 'gov-cairo',
        cityArea: 'Nasr City',
        street: 'Example',
        buildingNumber: '12',
      ),
    );
    await initializeFuture;
    expect(cubit.state.governorateId, 'gov-alexandria');
    expect(repository.searchCalls.map((call) => call.governorateId), [
      'gov-alexandria',
    ]);
    await cubit.close();
  });

  test(
    'new search clears isLoadingMore stuck by superseded loadMore',
    () async {
      final loadMoreCompleter = Completer<DiscoverySearchPage>();
      var calls = 0;
      final repository = FakeDiscoveryRepository(
        defaultAddress: const CustomerDefaultAddress(
          governorateId: 'gov-cairo',
          cityArea: 'Nasr City',
          street: 'Example',
          buildingNumber: '12',
        ),
        onSearch:
            ({
              required governorateId,
              serviceCategoryId,
              name,
              required sortBy,
              cursor,
              required limit,
              required forceRefresh,
            }) {
              calls++;
              if (cursor != null) return loadMoreCompleter.future;
              return Future.value(
                DiscoverySearchPage(
                  items: [testCard(id: 'p$calls')],
                  nextCursor: 'cursor-2',
                  hasMore: true,
                ),
              );
            },
      );
      final cubit = DiscoveryCubit(repository);
      await cubit.initialize();
      final loadMoreFuture = cubit.loadMore();
      expect(cubit.state.isLoadingMore, isTrue);

      await cubit.refresh();
      expect(cubit.state.isLoadingMore, isFalse);
      expect(cubit.state.status, DiscoveryStatus.populated);

      loadMoreCompleter.complete(
        const DiscoverySearchPage(items: [], hasMore: false),
      );
      await loadMoreFuture;
      expect(cubit.state.isLoadingMore, isFalse);
      await cubit.close();
    },
  );

  group('ProviderDetailsCubit', () {
    test('loads details and reviews with replies', () async {
      final repository = FakeDiscoveryRepository(
        reviewsPages: [
          DiscoveryReviewsPage(items: [testReview()], hasMore: false),
        ],
      );
      final cubit = ProviderDetailsCubit(repository, providerId: 'provider-1');
      await cubit.load();
      expect(cubit.state.status, ProviderDetailsStatus.populated);
      expect(cubit.state.details!.providerName, 'أحمد محمد');
      expect(cubit.state.reviews.single.reply!.text, 'شكرًا لثقتك.');
      await cubit.close();
    });

    test('reviews failure keeps details visible', () async {
      final repository = FakeDiscoveryRepository(
        reviewsError: const ApiException(message: 'raw', statusCode: 503),
      );
      final cubit = ProviderDetailsCubit(repository, providerId: 'provider-1');
      await cubit.load();
      expect(cubit.state.status, ProviderDetailsStatus.populated);
      expect(cubit.state.reviewsErrorMessage, isNotNull);
      await cubit.close();
    });

    test('details 404 shows not-available error', () async {
      final repository = FakeDiscoveryRepository(
        detailsError: const ApiException(message: 'raw', statusCode: 404),
      );
      final cubit = ProviderDetailsCubit(repository, providerId: 'gone');
      await cubit.load();
      expect(cubit.state.status, ProviderDetailsStatus.error);
      expect(cubit.state.errorMessage, contains('لم يعد متاحًا'));
      await cubit.close();
    });

    test('clears stale lastSyncedAt when refreshed result is fresh', () async {
      final syncedAt = DateTime.utc(2026, 12, 20, 5);
      var call = 0;
      final repository = FakeDiscoveryRepository(
        onGetDetails: (providerId, {required forceRefresh}) async {
          call++;
          return ProviderDetailsResult(
            details: testDetails(id: providerId),
            isStale: call == 1,
            lastSyncedAt: call == 1 ? syncedAt : null,
          );
        },
      );
      final cubit = ProviderDetailsCubit(repository, providerId: 'provider-1');
      await cubit.load();
      expect(cubit.state.lastSyncedAt, syncedAt);

      await cubit.load(forceRefresh: true);
      expect(cubit.state.isStale, isFalse);
      expect(cubit.state.lastSyncedAt, isNull);
      await cubit.close();
    });
  });
}
