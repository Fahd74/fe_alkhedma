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

  // Session-scoped, in-memory pagination metadata keyed by ownerUid::cacheKey.
  // Never persisted to Drift (offline pagination resume remains out of scope).
  final Map<String, ({String? nextCursor, bool hasMore})> _pendingSearchPaging =
      {};
  final Map<String, ({String? nextCursor, bool hasMore, DateTime fetchedAt})>
  _searchPaging = {};
  final Map<String, ({String? nextCursor, bool hasMore})>
  _pendingReviewsPaging = {};
  final Map<String, ({String? nextCursor, bool hasMore, DateTime fetchedAt})>
  _reviewsPaging = {};
  // Recovery already performed for scopeKey|limit|cacheSyncedAt, so a
  // full last page (hasMore=false, no cursor) is not refetched on every
  // repeated search within the TTL.
  final Set<String> _recoveredPaging = {};

  String _scopeKey(String cacheKey) => '$_ownerUid::$cacheKey';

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
    final scopeKey = _scopeKey(queryKey);
    var remoteAttempted = false;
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
          remoteAttempted = true;
          final page = await _remote.searchProviders(
            governorateId: governorateId,
            serviceCategoryId: serviceCategoryId,
            name: name,
            sortBy: sortBy,
            limit: limit,
          );
          _pendingSearchPaging[scopeKey] = (
            nextCursor: page.nextCursor,
            hasMore: page.hasMore,
          );
          return page.items;
        },
        writeSnapshot: (items, fetchedAt) async {
          await _store.writeSearchPage(
            ownerUid: _ownerUid,
            queryKey: queryKey,
            governorateId: governorateId,
            items: items,
            fetchedAt: fetchedAt,
          );
          final pending = _pendingSearchPaging.remove(scopeKey);
          if (pending != null) {
            _searchPaging[scopeKey] = (
              nextCursor: pending.nextCursor,
              hasMore: pending.hasMore,
              fetchedAt: fetchedAt.toUtc(),
            );
          }
        },
      );
      if (result.wasSessionInvalidated) {
        _pendingSearchPaging.remove(scopeKey);
        _searchPaging.remove(scopeKey);
      }
      final items = result.data;
      if (items == null) {
        if (result.error != null) throw result.error!;
        return const DiscoverySearchPage(items: [], hasMore: false);
      }
      final paging = _resolveSearchPaging(scopeKey, result);
      final recoveryKey =
          'search|$scopeKey|$limit|${result.lastSyncedAt?.toUtc()}';
      if (!result.isStale &&
          !result.fromNetwork &&
          !paging.hasMore &&
          paging.nextCursor == null &&
          items.length >= limit &&
          !_recoveredPaging.contains(recoveryKey)) {
        // Fresh cached full page after an app restart: the cursor is
        // session-only and unknown, so pagination would silently stop
        // online within the TTL. Refetch the first page to recover it;
        // on failure keep serving the cached page.
        try {
          final remotePage = await _remote.searchProviders(
            governorateId: governorateId,
            serviceCategoryId: serviceCategoryId,
            name: name,
            sortBy: sortBy,
            limit: limit,
          );
          _recoveredPaging.add(recoveryKey);
          _searchPaging[scopeKey] = (
            nextCursor: remotePage.nextCursor,
            hasMore: remotePage.hasMore,
            // Anchor to the cached snapshot so later cache hits resolve
            // this paging instead of recovering again.
            fetchedAt: result.lastSyncedAt?.toUtc() ?? DateTime.now().toUtc(),
          );
          return remotePage;
        } catch (_) {
          // Fall through to the cached page below.
        }
      }
      return DiscoverySearchPage(
        items: items,
        nextCursor: paging.nextCursor,
        hasMore: paging.hasMore,
        isStale: result.isStale,
        lastSyncedAt: result.lastSyncedAt,
        refreshError: result.error,
      );
    } catch (error) {
      _pendingSearchPaging.remove(scopeKey);
      // Coordinator/storage failure must not block an online search, but never
      // repeat a remote request that was already attempted.
      if (remoteAttempted || _isRemoteError(error)) rethrow;
      return _remote.searchProviders(
        governorateId: governorateId,
        serviceCategoryId: serviceCategoryId,
        name: name,
        sortBy: sortBy,
        limit: limit,
      );
    }
  }

  ({String? nextCursor, bool hasMore}) _resolveSearchPaging(
    String scopeKey,
    CacheRefreshResult<List<ProviderCardData>> result,
  ) {
    if (result.isStale) return (nextCursor: null, hasMore: false);
    final saved = _searchPaging[scopeKey];
    if (saved == null) return (nextCursor: null, hasMore: false);
    if (result.fromNetwork) {
      return (nextCursor: saved.nextCursor, hasMore: saved.hasMore);
    }
    final syncedAt = result.lastSyncedAt?.toUtc();
    if (syncedAt != null && saved.fetchedAt == syncedAt) {
      return (nextCursor: saved.nextCursor, hasMore: saved.hasMore);
    }
    return (nextCursor: null, hasMore: false);
  }

  ({String? nextCursor, bool hasMore}) _resolveReviewsPaging(
    String scopeKey,
    CacheRefreshResult<List<Review>> result,
  ) {
    if (result.isStale) return (nextCursor: null, hasMore: false);
    final saved = _reviewsPaging[scopeKey];
    if (saved == null) return (nextCursor: null, hasMore: false);
    if (result.fromNetwork) {
      return (nextCursor: saved.nextCursor, hasMore: saved.hasMore);
    }
    final syncedAt = result.lastSyncedAt?.toUtc();
    if (syncedAt != null && saved.fetchedAt == syncedAt) {
      return (nextCursor: saved.nextCursor, hasMore: saved.hasMore);
    }
    return (nextCursor: null, hasMore: false);
  }

  @override
  Future<ProviderDetailsResult> getProviderDetails(
    String providerId, {
    bool forceRefresh = false,
  }) async {
    var remoteAttempted = false;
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
        fetchRemote: () async {
          remoteAttempted = true;
          return (await _remote.getProviderDetails(providerId)).details;
        },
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
      if (remoteAttempted || _isRemoteError(error)) rethrow;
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
    final cacheKey = 'discovery:reviews:$providerId';
    final scopeKey = _scopeKey(cacheKey);
    var remoteAttempted = false;
    try {
      final result = await _coordinator.loadOrRefresh<List<Review>>(
        ownerUid: _ownerUid,
        cacheKey: cacheKey,
        category: CacheDataCategory.providerReviews,
        trigger: forceRefresh
            ? CacheRefreshTrigger.pullToRefresh
            : CacheRefreshTrigger.screenEntry,
        readCachedSnapshot: () =>
            _store.readReviews(ownerUid: _ownerUid, providerId: providerId),
        fetchRemote: () async {
          remoteAttempted = true;
          final remotePage = await _remote.listProviderReviews(
            providerId: providerId,
            limit: limit,
          );
          _pendingReviewsPaging[scopeKey] = (
            nextCursor: remotePage.nextCursor,
            hasMore: remotePage.hasMore,
          );
          return remotePage.items;
        },
        writeSnapshot: (items, fetchedAt) async {
          await _store.writeReviews(
            ownerUid: _ownerUid,
            providerId: providerId,
            reviews: items,
            fetchedAt: fetchedAt,
          );
          final pending = _pendingReviewsPaging.remove(scopeKey);
          if (pending != null) {
            _reviewsPaging[scopeKey] = (
              nextCursor: pending.nextCursor,
              hasMore: pending.hasMore,
              fetchedAt: fetchedAt.toUtc(),
            );
          }
        },
      );
      if (result.wasSessionInvalidated) {
        _pendingReviewsPaging.remove(scopeKey);
        _reviewsPaging.remove(scopeKey);
      }
      final items = result.data;
      if (items == null) {
        if (result.error != null) throw result.error!;
        return const DiscoveryReviewsPage(items: [], hasMore: false);
      }
      final paging = _resolveReviewsPaging(scopeKey, result);
      final recoveryKey =
          'reviews|$scopeKey|$limit|${result.lastSyncedAt?.toUtc()}';
      if (!result.isStale &&
          !result.fromNetwork &&
          !paging.hasMore &&
          paging.nextCursor == null &&
          items.length >= limit &&
          !_recoveredPaging.contains(recoveryKey)) {
        // Same restart recovery as search: a full fresh cached reviews
        // page must not silently lose online pagination.
        try {
          final remotePage = await _remote.listProviderReviews(
            providerId: providerId,
            limit: limit,
          );
          _recoveredPaging.add(recoveryKey);
          _reviewsPaging[scopeKey] = (
            nextCursor: remotePage.nextCursor,
            hasMore: remotePage.hasMore,
            fetchedAt: result.lastSyncedAt?.toUtc() ?? DateTime.now().toUtc(),
          );
          return remotePage;
        } catch (_) {
          // Fall through to the cached page below.
        }
      }
      return DiscoveryReviewsPage(
        items: items,
        nextCursor: paging.nextCursor,
        hasMore: paging.hasMore,
        isStale: result.isStale,
        lastSyncedAt: result.lastSyncedAt,
        refreshError: result.error,
      );
    } catch (error) {
      _pendingReviewsPaging.remove(scopeKey);
      if (remoteAttempted || _isRemoteError(error)) rethrow;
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
