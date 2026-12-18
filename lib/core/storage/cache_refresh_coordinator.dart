import 'dart:async';

import 'cache_freshness_policy.dart';
import 'encrypted_storage_service.dart';

enum CacheRefreshTrigger {
  screenEntry,
  pullToRefresh,
  appResume,
  connectivityRestored,
}

class CacheRefreshResult<T> {
  const CacheRefreshResult({
    required this.data,
    required this.state,
    required this.fromNetwork,
    required this.deduplicated,
    this.lastSyncedAt,
    this.expiresAt,
    this.error,
  });

  final T? data;
  final CacheFreshnessState state;
  final bool fromNetwork;
  final bool deduplicated;
  final DateTime? lastSyncedAt;
  final DateTime? expiresAt;
  final Object? error;

  bool get isStale => state == CacheFreshnessState.stale;
}

class CacheRefreshCoordinator {
  CacheRefreshCoordinator({
    required this.storage,
    DateTime Function()? clock,
  }) :
       _clock = clock ?? (() => DateTime.now().toUtc());

  final EncryptedStorageService storage;
  final DateTime Function() _clock;

  final Map<String, Future<CacheRefreshResult<dynamic>>> _inFlight = {};
  final Map<String, DateTime> _lastSuccessfulSyncByScope = {};

  String _scopeKey(String ownerUid, String cacheKey) => '$ownerUid::$cacheKey';

  Future<CacheRefreshResult<T>> loadOrRefresh<T>({
    required String ownerUid,
    required String cacheKey,
    required CacheDataCategory category,
    required CacheRefreshTrigger trigger,
    required Future<T?> Function() readCachedSnapshot,
    required Future<T> Function() fetchRemote,
    required Future<void> Function(T value, DateTime fetchedAt) writeSnapshot,
    bool isAppForegrounded = true,
    bool isOnline = true,
    String? serverVersion,
  }) async {
    final now = _clock();
    final cachedData = await readCachedSnapshot();
    final metadata = await storage.getCacheMetadata(
      ownerUid: ownerUid,
      cacheKey: cacheKey,
    );

    final evaluation = CacheFreshnessPolicy.evaluate(
      category: category,
      hasSnapshot: cachedData != null,
      fetchedAt: metadata?.fetchedAt,
      expiresAt: metadata?.expiresAt,
      now: now,
    );

    final scope = _scopeKey(ownerUid, cacheKey);
    final lastKnownSync =
        metadata?.fetchedAt.toUtc() ?? _lastSuccessfulSyncByScope[scope];

    final shouldAttemptRefresh = _shouldRefresh(
      trigger: trigger,
      state: evaluation.state,
      isOnline: isOnline,
      isAppForegrounded: isAppForegrounded,
    );

    if (!shouldAttemptRefresh) {
      return CacheRefreshResult<T>(
        data: cachedData,
        state: evaluation.state,
        fromNetwork: false,
        deduplicated: false,
        lastSyncedAt: lastKnownSync,
        expiresAt: evaluation.expiresAt,
      );
    }

    final existing = _inFlight[scope];
    if (existing != null) {
      final shared = await existing;
      return CacheRefreshResult<T>(
        data: (shared.data as T?) ?? cachedData,
        state: shared.state,
        fromNetwork: shared.fromNetwork,
        deduplicated: true,
        lastSyncedAt: shared.lastSyncedAt ?? lastKnownSync,
        expiresAt: shared.expiresAt ?? evaluation.expiresAt,
        error: shared.error,
      );
    }

    final future = _executeRefresh<T>(
      ownerUid: ownerUid,
      cacheKey: cacheKey,
      category: category,
      cachedData: cachedData,
      evaluation: evaluation,
      lastKnownSync: lastKnownSync,
      fetchRemote: fetchRemote,
      writeSnapshot: writeSnapshot,
      serverVersion: serverVersion,
    );

    _inFlight[scope] = future;
    try {
      final result = await future;
      return CacheRefreshResult<T>(
        data: result.data,
        state: result.state,
        fromNetwork: result.fromNetwork,
        deduplicated: false,
        lastSyncedAt: result.lastSyncedAt,
        expiresAt: result.expiresAt,
        error: result.error,
      );
    } finally {
      if (identical(_inFlight[scope], future)) {
        _inFlight.remove(scope);
      }
    }
  }

  Future<CacheRefreshResult<T>> _executeRefresh<T>({
    required String ownerUid,
    required String cacheKey,
    required CacheDataCategory category,
    required T? cachedData,
    required CacheFreshnessEvaluation evaluation,
    required DateTime? lastKnownSync,
    required Future<T> Function() fetchRemote,
    required Future<void> Function(T value, DateTime fetchedAt) writeSnapshot,
    String? serverVersion,
  }) async {
    final attemptAt = _clock();
    final scope = _scopeKey(ownerUid, cacheKey);

    try {
      final freshData = await fetchRemote();
      final fetchedAt = _clock();
      final expiresAt = CacheFreshnessPolicy.computeExpiresAt(
        category: category,
        fetchedAt: fetchedAt,
      );

      await writeSnapshot(freshData, fetchedAt);
      await storage.upsertCacheMetadata(
        ownerUid: ownerUid,
        cacheKey: cacheKey,
        dataType: category.name,
        fetchedAt: fetchedAt,
        expiresAt: expiresAt,
        serverVersion: serverVersion,
        lastAttemptAt: attemptAt,
      );

      _lastSuccessfulSyncByScope[scope] = fetchedAt;

      return CacheRefreshResult<T>(
        data: freshData,
        state: CacheFreshnessState.fresh,
        fromNetwork: true,
        deduplicated: false,
        lastSyncedAt: fetchedAt,
        expiresAt: expiresAt,
      );
    } catch (error) {
      await storage.upsertCacheMetadata(
        ownerUid: ownerUid,
        cacheKey: cacheKey,
        dataType: category.name,
        fetchedAt: lastKnownSync ?? attemptAt,
        expiresAt: evaluation.expiresAt,
        serverVersion: serverVersion,
        lastAttemptAt: attemptAt,
        lastError: error.runtimeType.toString(),
      );

      return CacheRefreshResult<T>(
        data: cachedData,
        state: cachedData == null
            ? CacheFreshnessState.missing
            : CacheFreshnessState.stale,
        fromNetwork: false,
        deduplicated: false,
        lastSyncedAt: lastKnownSync,
        expiresAt: evaluation.expiresAt,
        error: error,
      );
    }
  }

  bool _shouldRefresh({
    required CacheRefreshTrigger trigger,
    required CacheFreshnessState state,
    required bool isOnline,
    required bool isAppForegrounded,
  }) {
    if (!isOnline) return false;
    if (trigger == CacheRefreshTrigger.connectivityRestored &&
        !isAppForegrounded) {
      return false;
    }
    if (trigger == CacheRefreshTrigger.pullToRefresh) {
      return true;
    }
    return state != CacheFreshnessState.fresh;
  }

  void invalidateSession({String? ownerUid}) {
    if (ownerUid == null) {
      _inFlight.clear();
      _lastSuccessfulSyncByScope.clear();
      return;
    }
    final prefix = '$ownerUid::';
    _inFlight.removeWhere((key, _) => key.startsWith(prefix));
    _lastSuccessfulSyncByScope.removeWhere((key, _) => key.startsWith(prefix));
  }
}

