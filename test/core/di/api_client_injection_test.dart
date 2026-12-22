import 'dart:io';

import 'package:fe_alkhedma/core/config/app_config.dart';
import 'package:fe_alkhedma/core/di/injection_container.dart';
import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/network/auth_token_interceptor.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_repository.dart';
import 'package:fe_alkhedma/core/storage/cache_refresh_coordinator.dart';
import 'package:fe_alkhedma/features/media/application/media_image_service.dart';
import 'package:fe_alkhedma/features/media/data/media_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_auth_lifecycle_adapter.dart';

void main() {
  setUp(() async => sl.reset());
  tearDown(() async => sl.reset());

  test('shared client injects the current provider token', () async {
    String? authorization;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      authorization = request.headers.value(HttpHeaders.authorizationHeader);
      request.response
        ..statusCode = HttpStatus.ok
        ..write('{}');
      await request.response.close();
    });

    await initDependencies(
      config: AppConfig(
        apiBaseUrl: 'http://${server.address.address}:${server.port}',
        environment: 'test',
      ),
      tokenProvider: _testTokenProvider,
    );

    await sl<ApiClient>().get('/protected');

    expect(authorization, 'Bearer test-firebase-token');
    expect(sl.isRegistered<AuthTokenInterceptor>(), isTrue);
    expect(sl.isRegistered<CacheRefreshCoordinator>(), isTrue);
  });

  test('shared client fails closed when the provider has no token', () async {
    var requestCount = 0;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      requestCount++;
      await request.response.close();
    });

    await initDependencies(
      config: AppConfig(
        apiBaseUrl: 'http://${server.address.address}:${server.port}',
        environment: 'test',
      ),
      tokenProvider: _emptyTokenProvider,
    );

    await expectLater(
      sl<ApiClient>().get('/protected'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having((error) => error.code, 'code', 'UNAUTHENTICATED'),
      ),
    );

    expect(requestCount, 0);
  });

  test(
    'booking storage failure does not block dependency initialization',
    () async {
      final reported = <FlutterErrorDetails>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = previousOnError);

      var openCalls = 0;
      await initDependencies(
        config: const AppConfig(
          apiBaseUrl: 'http://localhost',
          environment: 'test',
        ),
        includeBookingDependencies: true,
        openStorage: () async {
          openCalls++;
          throw StateError('storage unavailable');
        },
      );

      expect(openCalls, 1);
      expect(reported, hasLength(1));
      expect(sl.isRegistered<BookingDraftPersistence>(), isTrue);
      expect(
        sl<BookingDraftPersistence>(),
        isA<UnavailableBookingDraftPersistence>(),
      );
      expect(sl.isRegistered<CacheRefreshCoordinator>(), isTrue);
    },
  );

  test(
    'production DI registers the media services and approved compression policy',
    () async {
      await initDependencies(
        config: const AppConfig(
          apiBaseUrl: 'https://example.invalid',
          environment: 'test',
        ),
        tokenProvider: _emptyTokenProvider,
      );

      expect(sl.isRegistered<MediaImageService>(), isTrue);
      expect(sl.isRegistered<MediaRepository>(), isTrue);
      final policy = sl<MediaCompressionPolicy>();
      expect(policy.minWidth, 1600);
      expect(policy.minHeight, 1600);
      expect(policy.quality, 80);
    },
  );

  test('production DI wires the notification auth lifecycle adapter', () async {
    SharedPreferences.setMockInitialValues({});
    await initDependencies(
      config: const AppConfig(
        apiBaseUrl: 'https://example.invalid',
        environment: 'test',
      ),
      tokenProvider: _emptyTokenProvider,
      includeNotificationDependencies: true,
    );

    expect(sl.isRegistered<NotificationAuthLifecycleAdapter>(), isTrue);
  });
}

Future<String?> _testTokenProvider({bool forceRefresh = false}) async =>
    'test-firebase-token';

Future<String?> _emptyTokenProvider({bool forceRefresh = false}) async => null;
