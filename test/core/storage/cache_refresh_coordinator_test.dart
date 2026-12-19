import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:fe_alkhedma/core/storage/app_database.dart';
import 'package:fe_alkhedma/core/storage/cache_freshness_policy.dart';
import 'package:fe_alkhedma/core/storage/cache_refresh_coordinator.dart';
import 'package:fe_alkhedma/core/storage/cache_refresh_lifecycle.dart';
import 'package:fe_alkhedma/core/storage/database_key_manager.dart';
import 'package:fe_alkhedma/core/storage/encrypted_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory supportDirectory;
  late AppDatabase database;
  late EncryptedStorageService storage;

  setUp(() async {
    supportDirectory = await Directory.systemTemp.createTemp('cache-refresh-');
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

  CacheRefreshCoordinator coordinator(DateTime now) =>
      CacheRefreshCoordinator(storage: storage, clock: () => now);

  test(
    'failed first refresh keeps cached data stale and writes no success time',
    () async {
      final result = await coordinator(DateTime.utc(2026, 12, 19))
          .loadOrRefresh(
            ownerUid: 'owner-a',
            cacheKey: 'bookings',
            category: CacheDataCategory.activeBookings,
            trigger: CacheRefreshTrigger.screenEntry,
            readCachedSnapshot: () async => 'old snapshot',
            fetchRemote: () async => throw StateError('offline'),
            writeSnapshot: (_, _) async {},
          );

      expect(result.data, 'old snapshot');
      expect(result.state, CacheFreshnessState.stale);
      expect(result.lastSyncedAt, isNull);
      expect(
        await storage.getCacheMetadata(
          ownerUid: 'owner-a',
          cacheKey: 'bookings',
        ),
        isNull,
      );
    },
  );

  test(
    'snapshot without success metadata is stale, never implicitly fresh',
    () {
      final result = CacheFreshnessPolicy.evaluate(
        category: CacheDataCategory.activeBookings,
        hasSnapshot: true,
        now: DateTime.utc(2026, 12, 19),
      );

      expect(result.state, CacheFreshnessState.stale);
      expect(result.hasSnapshot, isTrue);
    },
  );

  test('failed refresh preserves last successful freshness metadata', () async {
    final lastSuccess = DateTime.utc(2026, 12, 18, 8);
    await storage.upsertCacheMetadata(
      ownerUid: 'owner-a',
      cacheKey: 'bookings',
      dataType: CacheDataCategory.activeBookings.name,
      fetchedAt: lastSuccess,
      expiresAt: lastSuccess.add(const Duration(minutes: 5)),
      serverVersion: 'v3',
    );

    final result = await coordinator(DateTime.utc(2026, 12, 19)).loadOrRefresh(
      ownerUid: 'owner-a',
      cacheKey: 'bookings',
      category: CacheDataCategory.activeBookings,
      trigger: CacheRefreshTrigger.screenEntry,
      readCachedSnapshot: () async => 'cached',
      fetchRemote: () async => throw StateError('offline'),
      writeSnapshot: (_, _) async {},
      serverVersion: 'wrong-new-version',
    );

    final metadata = await storage.getCacheMetadata(
      ownerUid: 'owner-a',
      cacheKey: 'bookings',
    );
    expect(result.state, CacheFreshnessState.stale);
    expect(metadata!.fetchedAt.isAtSameMomentAs(lastSuccess), isTrue);
    expect(
      metadata.expiresAt!.isAtSameMomentAs(
        lastSuccess.add(const Duration(minutes: 5)),
      ),
      isTrue,
    );
    expect(metadata.serverVersion, 'v3');
    expect(metadata.lastError, 'StateError');
  });

  test(
    'snapshot and freshness metadata roll back together on write failure',
    () async {
      final now = DateTime.utc(2026, 12, 19, 8);
      final result = await coordinator(now).loadOrRefresh(
        ownerUid: 'owner-a',
        cacheKey: 'search',
        category: CacheDataCategory.discoverySearch,
        trigger: CacheRefreshTrigger.screenEntry,
        readCachedSnapshot: () async => null,
        fetchRemote: () async => 'fresh',
        writeSnapshot: (_, fetchedAt) async {
          await storage.upsertSearchPage(
            ownerUid: 'owner-a',
            queryKey: 'search',
            orderedProviderIds: const ['p1'],
            fetchedAt: fetchedAt,
          );
          throw StateError('metadata write should roll back snapshot');
        },
      );

      expect(result.state, CacheFreshnessState.missing);
      expect(
        await database.select(database.cachedSearchPageEntries).get(),
        isEmpty,
      );
      expect(
        await storage.getCacheMetadata(ownerUid: 'owner-a', cacheKey: 'search'),
        isNull,
      );
    },
  );

  test('logout invalidates an in-flight refresh before it writes', () async {
    final fetchStarted = Completer<void>();
    final remoteResult = Completer<String>();
    final subject = coordinator(DateTime.utc(2026, 12, 19));
    var wroteSnapshot = false;
    final future = subject.loadOrRefresh(
      ownerUid: 'owner-a',
      cacheKey: 'search',
      category: CacheDataCategory.discoverySearch,
      trigger: CacheRefreshTrigger.screenEntry,
      readCachedSnapshot: () async => null,
      fetchRemote: () {
        fetchStarted.complete();
        return remoteResult.future;
      },
      writeSnapshot: (_, _) async {
        wroteSnapshot = true;
      },
    );
    await fetchStarted.future;
    subject.invalidateSession(ownerUid: 'owner-a');
    remoteResult.complete('late response');

    final result = await future;
    expect(result.wasSessionInvalidated, isTrue);
    expect(wroteSnapshot, isFalse);
    expect(
      await storage.getCacheMetadata(ownerUid: 'owner-a', cacheKey: 'search'),
      isNull,
    );
  });

  test('deduplicates overlapping refreshes by owner and cache key', () async {
    final fetchStarted = Completer<void>();
    final remoteResult = Completer<String>();
    var fetchCount = 0;
    final subject = coordinator(DateTime.utc(2026, 12, 19));

    Future<CacheRefreshResult<String>> load() => subject.loadOrRefresh<String>(
      ownerUid: 'owner-a',
      cacheKey: 'search',
      category: CacheDataCategory.discoverySearch,
      trigger: CacheRefreshTrigger.screenEntry,
      readCachedSnapshot: () async => null,
      fetchRemote: () {
        fetchCount++;
        fetchStarted.complete();
        return remoteResult.future;
      },
      writeSnapshot: (_, _) async {},
    );

    final first = load();
    await fetchStarted.future;
    final second = load();
    remoteResult.complete('server data');
    final results = await Future.wait([first, second]);

    expect(fetchCount, 1);
    expect(results.map((value) => value.data), everyElement('server data'));
    expect(results.where((value) => value.deduplicated), hasLength(1));
  });

  test(
    'screen, resume and foreground connectivity triggers reach registered targets',
    () async {
      final triggers = <CacheRefreshTrigger>[];
      final subject = coordinator(DateTime.utc(2026, 12, 19));
      final unregister = subject.registerRefreshTarget(
        ownerUid: 'owner-a',
        cacheKey: 'search',
        refresh: (trigger, _) async => triggers.add(trigger),
      );
      await Future<void>.delayed(Duration.zero);
      await subject.notifyTrigger(CacheRefreshTrigger.appResume);
      await subject.notifyTrigger(
        CacheRefreshTrigger.connectivityRestored,
        isAppForegrounded: false,
      );
      await subject.notifyTrigger(CacheRefreshTrigger.connectivityRestored);

      expect(triggers, [
        CacheRefreshTrigger.screenEntry,
        CacheRefreshTrigger.appResume,
        CacheRefreshTrigger.connectivityRestored,
      ]);
      unregister();
      await subject.notifyTrigger(CacheRefreshTrigger.appResume);
      expect(triggers, hasLength(3));
    },
  );

  testWidgets('Navigator screen entry refreshes the active registered target', (
    tester,
  ) async {
    final triggers = <CacheRefreshTrigger>[];
    final subject = coordinator(DateTime.utc(2026, 12, 19));
    final unregister = subject.registerRefreshTarget(
      ownerUid: 'owner-a',
      cacheKey: 'booking-details:booking-1',
      refresh: (trigger, _) async => triggers.add(trigger),
    );
    triggers.clear();

    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [
          CacheRefreshRouteObserver(coordinatorProvider: () => subject),
        ],
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const Text('next page')),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    triggers.clear();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(triggers, [CacheRefreshTrigger.screenEntry]);
    unregister();
  });
}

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
