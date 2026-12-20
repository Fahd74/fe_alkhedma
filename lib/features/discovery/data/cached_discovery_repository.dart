import '../../../core/network/api_exceptions.dart';
import '../../../core/storage/cache_freshness_policy.dart';
import '../../reviews/domain/review_models.dart';
import '../../../core/storage/cache_refresh_coordinator.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';
import 'discovery_cache_store.dart';

/// Cache-aware decorator: first search page (15m TTL), provider details and
/// first reviews page (30m TTL) go through [CacheRefreshCoordinator] so
/// stale data is shown honestly with last-sync time after a failed refresh.
/// Later pages are network-only. Any cache-layer failure falls back to the
/// network so a broken local store never blocks discovery.
class CachedDiscoveryRepository implements DiscoveryRepository {
  CachedDiscoveryRepository({
    required this._remote,
    required this._coordinator,
    required this._store,
    required this._ownerUid,
  });

  final DiscoveryRepository _remote;
  final CacheRefreshCoordinator _coordinator;
  final DiscoveryCacheStore _store;
  final String _ownerUid;

  static String searchQueryKey({
    required String governorateId,
    String? serviceCategoryId,
    String? name,
    required DiscoverySort sortBy,
  }) {
    final cleanName = (name ?? '').trim().toLowerCase();
    return 'discovery:search:$governorateId:${serviceCategoryId ?? ''}:'
        '$cleanName:${sortBy.apiValue}';
  }

  @override
  Future<DiscoverySearchPage> searchProviders({
    required String governorateId,
    String? serviceCategoryId,
    String? name,
    DiscoverySort sortBy = DiscoverySort.rating,
    String? cursor,
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    if (cursor != null && cursor.isNotEmpty) {
      return _remote.searchProviders(
        governorateId: governorateId,
        serviceCategoryId: serviceCategoryId,
        name: name,
        sortBy: sortBy,
        cursor: cursor,
        limit: limit,
      );
    }
    final queryKey = searchQueryKey(
      governorateId: governorateId,
      serviceCategoryId: serviceCategoryId,
      name: name,
      sortBy: sortBy,
    );
    try {
      final result = await _coordinator.loadOrRefresh<List<ProviderCardData>>(
        ownerUid: _ownerUid,
        cacheKey: queryKey,
        category: CacheDataCategory.discoverySearch,
        trigger: forceRefresh
            ? CacheRefreshTrigger.pullToRefresh
            : CacheRefreshTrigger.screenEntry,
        readCachedSnapshot: () =>
            _store.readSearchPage(ownerUid: _ownerUid, queryKey: queryKey),
        fetchRemote: () async {
          final page = await _remote.searchProviders(
            governorateId: governorateId,
            serviceCategoryId: serviceCategoryId,
            name: name,
            sortBy: sortBy,
            limit: limit,
          );
          _lastRemotePage = page;
          return page.items;
        },
        writeSnapshot: (items, fetchedAt) => _store.writeSearchPage(
          ownerUid: _ownerUid,
          queryKey: queryKey,
          governorateId: governorateId,
          items: items,
          fetchedAt: fetchedAt,
        ),
      );
      final items = result.data;
      if (items == null) {
        if (result.error != null) throw result.error!;
        return const DiscoverySearchPage(items: [], hasMore: false);
      }
      final remotePage = result.fromNetwork ? _lastRemotePage : null;
      return DiscoverySearchPage(
        items: items,
        nextCursor: remotePage?.nextCursor,
        hasMore: remotePage?.hasMore ?? false,
        isStale: result.isStale,
        lastSyncedAt: result.lastSyncedAt,
        refreshError: result.error,
      );
    } catch (error) {
      // Coordinator/storage failure must not block an online search, but a
      // genuine remote error with no cached data must surface as-is.
      if (_isRemoteError(error)) rethrow;
      return _remote.searchProviders(
        governorateId: governorateId,
        serviceCategoryId: serviceCategoryId,
        name: name,
        sortBy: sortBy,
        limit: limit,
      );
    }
  }

  DiscoverySearchPage? _lastRemotePage;

  @override
  Future<ProviderDetailsResult> getProviderDetails(
    String providerId, {
    bool forceRefresh = false,
  }) async {
    try {
      final result = await _coordinator.loadOrRefresh<ProviderDetailsData>(
        ownerUid: _ownerUid,
        cacheKey: 'discovery:details:$providerId',
        category: CacheDataCategory.providerDetails,
        trigger: forceRefresh
            ? CacheRefreshTrigger.pullToRefresh
            : CacheRefreshTrigger.screenEntry,
        readCachedSnapshot: () =>
            _store.readDetails(ownerUid: _ownerUid, providerId: providerId),
        fetchRemote: () async =>
            (await _remote.getProviderDetails(providerId)).details,
        writeSnapshot: (details, fetchedAt) => _store.writeDetails(
          ownerUid: _ownerUid,
          details: details,
          fetchedAt: fetchedAt,
        ),
      );
      final details = result.data;
      if (details == null) {
        if (result.error != null) throw result.error!;
        return await _remote.getProviderDetails(providerId);
      }
      return ProviderDetailsResult(
        details: details,
        isStale: result.isStale,
        lastSyncedAt: result.lastSyncedAt,
        refreshError: result.error,
      );
    } catch (error) {
      if (_isRemoteError(error)) rethrow;
      return _remote.getProviderDetails(providerId);
    }
  }

  @override
  Future<DiscoveryReviewsPage> listProviderReviews({
    required String providerId,
    String? cursor,
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    if (cursor != null && cursor.isNotEmpty) {
      return _remote.listProviderReviews(
        providerId: providerId,
        cursor: cursor,
        limit: limit,
      );
    }
    try {
      DiscoveryReviewsPage? remotePage;
      final result = await _coordinator.loadOrRefresh<List<Review>>(
        ownerUid: _ownerUid,
        cacheKey: 'discovery:reviews:$providerId',
        category: CacheDataCategory.providerReviews,
        trigger: forceRefresh
            ? CacheRefreshTrigger.pullToRefresh
            : CacheRefreshTrigger.screenEntry,
        readCachedSnapshot: () async {
          final cached = await _store.readReviews(
            ownerUid: _ownerUid,
            providerId: providerId,
          );
          return cached;
        },
        fetchRemote: () async {
          remotePage = await _remote.listProviderReviews(
            providerId: providerId,
            limit: limit,
          );
          return remotePage!.items;
        },
        writeSnapshot: (items, fetchedAt) => _store.writeReviews(
          ownerUid: _ownerUid,
          providerId: providerId,
          reviews: items,
          fetchedAt: fetchedAt,
        ),
      );
      final items = result.data;
      if (items == null) {
        if (result.error != null) throw result.error!;
        return const DiscoveryReviewsPage(items: [], hasMore: false);
      }
      return DiscoveryReviewsPage(
        items: items,
        nextCursor: result.fromNetwork ? remotePage?.nextCursor : null,
        hasMore: result.fromNetwork ? (remotePage?.hasMore ?? false) : false,
        isStale: result.isStale,
        lastSyncedAt: result.lastSyncedAt,
        refreshError: result.error,
      );
    } catch (error) {
      if (_isRemoteError(error)) rethrow;
      return _remote.listProviderReviews(providerId: providerId, limit: limit);
    }
  }

  @override
  Future<Uri?> resolveProfilePictureUrl(String? mediaAssetId) =>
      _remote.resolveProfilePictureUrl(mediaAssetId);

  @override
  Future<CustomerDefaultAddress?> loadDefaultAddress() =>
      _remote.loadDefaultAddress();

  bool _isRemoteError(Object error) =>
      error is ApiException ||
      error is FormatException ||
      error is ArgumentError;
}
