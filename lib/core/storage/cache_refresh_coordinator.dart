import 'dart:async';

import 'package:flutter/foundation.dart';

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
  bool get wasSessionInvalidated => error is CacheSessionInvalidated;
}

class CacheSessionInvalidated implements Exception {
  const CacheSessionInvalidated();
}

typedef CacheRefreshTarget =
    Future<void> Function(CacheRefreshTrigger trigger, int sessionGeneration);

class CacheRefreshCoordinator {
  CacheRefreshCoordinator({
    required FutureOr<EncryptedStorageService> storage,
    DateTime Function()? clock,
  }) : _storage = Future.value(storage),
       _clock = clock ?? (() => DateTime.now().toUtc());

  final Future<EncryptedStorageService> _storage;
  final DateTime Function() _clock;

  final Map<String, Future<CacheRefreshResult<dynamic>>> _inFlight = {};
  final Map<String, DateTime> _lastSuccessfulSyncByScope = {};
  final Map<String, int> _sessionGenerationByOwner = {};
  final Map<String, CacheRefreshTarget> _refreshTargets = {};

  String _scopeKey(String ownerUid, String cacheKey) => '$ownerUid::$cacheKey';

  int _generation(String ownerUid) =>
      _sessionGenerationByOwner.putIfAbsent(ownerUid, () => 0);

  VoidCallback registerRefreshTarget({
    required String ownerUid,
    required String cacheKey,
    required CacheRefreshTarget refresh,
  }) {
    final scope = _scopeKey(ownerUid, cacheKey);
    final generation = _generation(ownerUid);
    late final CacheRefreshTarget registeredRefresh;
    registeredRefresh = (trigger, _) async {
      if (!_isCurrentSession(ownerUid, generation)) return;
      await refresh(trigger, generation);
    };
    _refreshTargets[scope] = registeredRefresh;
    unawaited(
      _invokeTarget(scope, registeredRefresh, CacheRefreshTrigger.screenEntry),
    );
    return () {
      if (identical(_refreshTargets[scope], registeredRefresh)) {
        _refreshTargets.remove(scope);
      }
    };
  }

  Future<void> notifyTrigger(
    CacheRefreshTrigger trigger, {
    bool isAppForegrounded = true,
  }) async {
    if (trigger == CacheRefreshTrigger.connectivityRestored &&
        !isAppForegrounded) {
      return;
    }
    final targets = _refreshTargets.entries.toList(growable: false);
    await Future.wait(
      targets.map((entry) => _invokeTarget(entry.key, entry.value, trigger)),
    );
  }

  Future<void> _invokeTarget(
    String scope,
    CacheRefreshTarget target,
    CacheRefreshTrigger trigger,
  ) async {
    final ownerUid = scope.split('::').first;
    final generation = _generation(ownerUid);
    if (!identical(_refreshTargets[scope], target) ||
        !_isCurrentSession(ownerUid, generation)) {
      return;
    }
    await target(trigger, generation);
  }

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
    int? sessionGeneration,
  }) {
    final generation = sessionGeneration ?? _generation(ownerUid);
    _sessionGenerationByOwner.putIfAbsent(ownerUid, () => 0);
    if (!_isCurrentSession(ownerUid, generation)) {
      return Future.value(_invalidatedResult<T>());
    }
    final scope = _scopeKey(ownerUid, cacheKey);
    final existing = _inFlight[scope];
    if (existing != null) {
      return existing.then((shared) {
        if (!_isCurrentSession(ownerUid, generation)) {
          return _invalidatedResult<T>();
        }
        return CacheRefreshResult<T>(
          data: shared.data as T?,
          state: shared.state,
          fromNetwork: shared.fromNetwork,
          deduplicated: true,
          lastSyncedAt: shared.lastSyncedAt,
          expiresAt: shared.expiresAt,
          error: shared.error,
        );
      });
    }

    final future = _loadOrRefresh<T>(
      ownerUid: ownerUid,
      cacheKey: cacheKey,
      category: category,
      trigger: trigger,
      readCachedSnapshot: readCachedSnapshot,
      fetchRemote: fetchRemote,
      writeSnapshot: writeSnapshot,
      isAppForegrounded: isAppForegrounded,
      isOnline: isOnline,
      serverVersion: serverVersion,
      generation: generation,
    );
    _inFlight[scope] = future;
    return future.whenComplete(() {
      if (identical(_inFlight[scope], future)) {
        _inFlight.remove(scope);
      }
    });
  }

  Future<CacheRefreshResult<T>> _loadOrRefresh<T>({
    required String ownerUid,
    required String cacheKey,
    required CacheDataCategory category,
    required CacheRefreshTrigger trigger,
    required Future<T?> Function() readCachedSnapshot,
    required Future<T> Function() fetchRemote,
    required Future<void> Function(T value, DateTime fetchedAt) writeSnapshot,
    required bool isAppForegrounded,
    required bool isOnline,
    required String? serverVersion,
    required int generation,
  }) async {
    final storage = await _storage;
    final now = _clock();
    final cachedData = await readCachedSnapshot();
    if (!_isCurrentSession(ownerUid, generation)) {
      return _invalidatedResult<T>();
    }
    final metadata = await storage.getCacheMetadata(
      ownerUid: ownerUid,
      cacheKey: cacheKey,
    );
    if (!_isCurrentSession(ownerUid, generation)) {
      return _invalidatedResult<T>();
    }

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

    return _executeRefresh<T>(
      ownerUid: ownerUid,
      cacheKey: cacheKey,
      category: category,
      cachedData: cachedData,
      evaluation: evaluation,
      lastKnownSync: lastKnownSync,
      generation: generation,
      fetchRemote: fetchRemote,
      writeSnapshot: writeSnapshot,
      serverVersion: serverVersion,
    );
  }

  Future<CacheRefreshResult<T>> _executeRefresh<T>({
    required String ownerUid,
    required String cacheKey,
    required CacheDataCategory category,
    required T? cachedData,
    required CacheFreshnessEvaluation evaluation,
    required DateTime? lastKnownSync,
    required int generation,
    required Future<T> Function() fetchRemote,
    required Future<void> Function(T value, DateTime fetchedAt) writeSnapshot,
    String? serverVersion,
  }) async {
    final attemptAt = _clock();
    final storage = await _storage;
    final scope = _scopeKey(ownerUid, cacheKey);

    try {
      final freshData = await fetchRemote();
      _requireCurrentSession(ownerUid, generation);
      final fetchedAt = _clock();
      final expiresAt = CacheFreshnessPolicy.computeExpiresAt(
        category: category,
        fetchedAt: fetchedAt,
      );

      await storage.database.transaction(() async {
        _requireCurrentSession(ownerUid, generation);
        await writeSnapshot(freshData, fetchedAt);
        _requireCurrentSession(ownerUid, generation);
        await storage.upsertCacheMetadata(
          ownerUid: ownerUid,
          cacheKey: cacheKey,
          dataType: category.name,
          fetchedAt: fetchedAt,
          expiresAt: expiresAt,
          serverVersion: serverVersion,
          lastAttemptAt: attemptAt,
        );
        _requireCurrentSession(ownerUid, generation);
      });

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
      if (!_isCurrentSession(ownerUid, generation)) {
        return _invalidatedResult<T>();
      }
      final metadata = await storage.getCacheMetadata(
        ownerUid: ownerUid,
        cacheKey: cacheKey,
      );
      if (!_isCurrentSession(ownerUid, generation)) {
        return _invalidatedResult<T>();
      }

      // A failed read is an attempt, not a successful synchronization. Keep
      // the previous successful timestamp and version, if one exists.
      if (metadata != null) {
        await storage.upsertCacheMetadata(
          ownerUid: ownerUid,
          cacheKey: cacheKey,
          dataType: metadata.dataType,
          fetchedAt: metadata.fetchedAt,
          expiresAt: metadata.expiresAt,
          serverVersion: metadata.serverVersion,
          lastAttemptAt: attemptAt,
          lastError: error.runtimeType.toString(),
        );
      }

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
    if (trigger == CacheRefreshTrigger.pullToRefresh) return true;
    return state != CacheFreshnessState.fresh;
  }

  void invalidateSession({String? ownerUid}) {
    if (ownerUid == null) {
      for (final owner in _sessionGenerationByOwner.keys.toList()) {
        _sessionGenerationByOwner[owner] = _generation(owner) + 1;
      }
      _inFlight.clear();
      _lastSuccessfulSyncByScope.clear();
      _refreshTargets.clear();
      return;
    }
    _sessionGenerationByOwner[ownerUid] = _generation(ownerUid) + 1;
    final prefix = '$ownerUid::';
    _inFlight.removeWhere((key, _) => key.startsWith(prefix));
    _lastSuccessfulSyncByScope.removeWhere((key, _) => key.startsWith(prefix));
    _refreshTargets.removeWhere((key, _) => key.startsWith(prefix));
  }

  bool _isCurrentSession(String ownerUid, int generation) =>
      _generation(ownerUid) == generation;

  void _requireCurrentSession(String ownerUid, int generation) {
    if (!_isCurrentSession(ownerUid, generation)) {
      throw const CacheSessionInvalidated();
    }
  }

  CacheRefreshResult<T> _invalidatedResult<T>() => CacheRefreshResult<T>(
    data: null,
    state: CacheFreshnessState.missing,
    fromNetwork: false,
    deduplicated: false,
    error: const CacheSessionInvalidated(),
  );
}
