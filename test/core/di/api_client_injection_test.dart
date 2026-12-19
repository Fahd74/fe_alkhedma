import 'dart:io';

import 'package:fe_alkhedma/core/config/app_config.dart';
import 'package:fe_alkhedma/core/di/injection_container.dart';
import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/network/auth_token_interceptor.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_repository.dart';
import 'package:fe_alkhedma/core/storage/cache_refresh_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';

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
      await initDependencies(
        config: const AppConfig(
          apiBaseUrl: 'http://localhost',
          environment: 'test',
        ),
        includeBookingDependencies: true,
        openStorage: () async => throw StateError('storage unavailable'),
      );

      expect(sl.isRegistered<BookingDraftPersistence>(), isTrue);
      expect(
        sl<BookingDraftPersistence>(),
        isA<UnavailableBookingDraftPersistence>(),
      );
    },
  );
}

Future<String?> _testTokenProvider({bool forceRefresh = false}) async =>
    'test-firebase-token';

Future<String?> _emptyTokenProvider({bool forceRefresh = false}) async => null;
