import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fe_alkhedma/core/firebase/firebase_configuration.dart';
import 'package:fe_alkhedma/core/network/network.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiException status mapping', () {
    test('identifies 401, 403, 404, 409, and validation errors', () {
      const e401 = ApiException(message: 'Unauth', statusCode: 401);
      const e403 = ApiException(message: 'Forbidden', statusCode: 403);
      const e404 = ApiException(message: 'Not found', statusCode: 404);
      const e409 = ApiException(message: 'Conflict', statusCode: 409);
      const e422 = ApiException(
        message: 'Invalid',
        statusCode: 422,
        fieldErrors: {'phone': 'Invalid phone'},
      );

      expect(e401.isUnauthorized, isTrue);
      expect(e403.isForbidden, isTrue);
      expect(e404.isNotFound, isTrue);
      expect(e409.isConflict, isTrue);
      expect(e422.isValidationError, isTrue);
    });
  });

  group('AuthTokenInterceptor', () {
    test('attaches Bearer token when requiresAuth is true', () async {
      const interceptor = AuthTokenInterceptor(
        tokenProvider: _fakeTokenProvider,
      );

      final headers = await interceptor.attachAuthHeader(
        headers: {
          'Accept': 'application/json',
          'authorization': 'Bearer stale-token',
        },
        requiresAuth: true,
      );

      expect(headers['Authorization'], 'Bearer test-firebase-token');
      expect(headers.containsKey('authorization'), isFalse);
    });

    test('skips Authorization header when requiresAuth is false', () async {
      const interceptor = AuthTokenInterceptor(
        tokenProvider: _fakeTokenProvider,
      );

      final headers = await interceptor.attachAuthHeader(
        headers: {'Accept': 'application/json'},
        requiresAuth: false,
      );

      expect(headers.containsKey('Authorization'), isFalse);
    });

    test('rejects a protected request when the token is unavailable', () async {
      var requestCount = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        requestCount++;
        request.response.close();
      });

      final client = ApiClient(
        baseUrl: 'http://${server.address.address}:${server.port}',
        authInterceptor: const AuthTokenInterceptor(),
      );

      await expectLater(
        client.get(
          '/protected',
          options: const RequestOptions(
            headers: {'Authorization': 'Bearer caller-supplied-token'},
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 401)
              .having((error) => error.code, 'code', 'UNAUTHENTICATED'),
        ),
      );
      await server.close(force: true);
      expect(requestCount, 0);
    });
  });

  group('PaginatedResponse & RequestOptions', () {
    test('parses items and cursor metadata accurately', () {
      final page = PaginatedResponse<String>.fromJson({
        'data': [
          {'id': '1'},
          {'id': '2'},
        ],
        'pagination': {'nextCursor': 'cursor_abc', 'hasMore': true},
      }, (item) => item['id'] as String);

      expect(page.items, ['1', '2']);
      expect(page.nextCursor, 'cursor_abc');
      expect(page.hasMore, isTrue);
    });

    test('generates non-empty idempotency keys', () {
      final key1 = RequestOptions.generateIdempotencyKey();
      expect(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch(key1),
        isTrue,
      );
    });
  });

  group('ApiClient HTTP contract behavior', () {
    test(
      'attaches the provided Firebase token to protected requests',
      () async {
        String? authorization;
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.listen((request) async {
          authorization = request.headers.value(
            HttpHeaders.authorizationHeader,
          );
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write('{}');
          await request.response.close();
        });

        final client = ApiClient(
          baseUrl: 'http://${server.address.address}:${server.port}',
          authInterceptor: const AuthTokenInterceptor(
            tokenProvider: _fakeTokenProvider,
          ),
        );
        await client.get('/protected');

        await server.close(force: true);
        expect(authorization, 'Bearer test-firebase-token');
      },
    );

    test(
      'sends expectedVersion in the JSON body and preserves idempotency key',
      () async {
        late Map<String, String> requestHeaders;
        late Map<String, dynamic> requestBody;
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.listen((request) async {
          requestHeaders = {
            'idempotency-key': request.headers.value('Idempotency-Key') ?? '',
            'expected-version-header':
                request.headers.value('X-Expected-Version') ?? '',
          };
          requestBody = jsonDecode(
            await utf8.decoder.bind(request).join(),
          ) as Map<String, dynamic>;
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'data': {'id': 'booking-1'},
                'meta': {'requestId': 'r1'},
              }),
            );
          await request.response.close();
        });

        final client = ApiClient(
          baseUrl: 'http://${server.address.address}:${server.port}',
        );
        await client.post(
          '/bookings/booking-1/offers',
          body: {'amountPiastres': 30000},
          options: const RequestOptions(
            requiresAuth: false,
            expectedVersion: 4,
            idempotencyKey: '5b452c33-d988-47a7-8f12-7c993877ce16',
          ),
        );

        await server.close(force: true);
        expect(
          requestHeaders['idempotency-key'],
          '5b452c33-d988-47a7-8f12-7c993877ce16',
        );
        expect(requestHeaders['expected-version-header'], isEmpty);
        expect(requestBody, {'amountPiastres': 30000, 'expectedVersion': 4});
      },
    );

    test('maps the approved nested API error envelope', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        request.response
          ..statusCode = HttpStatus.conflict
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'error': {
                'code': 'VERSION_CONFLICT',
                'message': 'راجع حالة الحجز الحالية',
                'details': {
                  'fieldErrors': {
                    'expectedVersion': ['stale'],
                  },
                },
              },
              'meta': {'requestId': 'r2'},
            }),
          );
        await request.response.close();
      });

      final client = ApiClient(
        baseUrl: 'http://${server.address.address}:${server.port}',
      );
      await expectLater(
        client.get(
          '/bookings/booking-1',
          options: const RequestOptions(requiresAuth: false),
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 409)
              .having((error) => error.code, 'code', 'VERSION_CONFLICT')
              .having(
                (error) => error.message,
                'message',
                'راجع حالة الحجز الحالية',
              )
              .having(
                (error) => error.fieldErrors?['expectedVersion'],
                'fieldErrors',
                ['stale'],
              ),
        ),
      );
      await server.close(force: true);
    });

    test(
      'maps authentication, authorization, not-found, and validation errors',
      () async {
        const errorCodes = {
          401: 'UNAUTHENTICATED',
          403: 'FORBIDDEN',
          404: 'NOT_FOUND',
          422: 'VALIDATION_ERROR',
        };
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.listen((request) async {
          final statusCode = int.parse(request.uri.pathSegments.single);
          request.response
            ..statusCode = statusCode
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'error': {
                  'code': errorCodes[statusCode],
                  'message': 'error-$statusCode',
                  if (statusCode == 422)
                    'details': {
                      'fieldErrors': {
                        'email': ['INVALID_FORMAT'],
                      },
                    },
                },
                'meta': {'requestId': 'request-$statusCode'},
              }),
            );
          await request.response.close();
        });

        final client = ApiClient(
          baseUrl: 'http://${server.address.address}:${server.port}',
        );
        for (final statusCode in errorCodes.keys) {
          await expectLater(
            client.get(
              '/$statusCode',
              options: const RequestOptions(requiresAuth: false),
            ),
            throwsA(
              isA<ApiException>()
                  .having((error) => error.statusCode, 'statusCode', statusCode)
                  .having((error) => error.code, 'code', errorCodes[statusCode])
                  .having(
                    (error) => error.message,
                    'message',
                    contains(RegExp(r'[\u0600-\u06FF]')),
                  )
                  .having(
                    (error) => error.isValidationError,
                    'isValidationError',
                    statusCode == 422,
                  )
                  .having(
                    (error) => error.fieldErrors?['email'],
                    'email field errors',
                    statusCode == 422 ? equals(['INVALID_FORMAT']) : isNull,
                  ),
            ),
          );
        }

        await server.close(force: true);
      },
    );

    test('preserves full details and parses 429 Retry-After header in Arabic', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        if (request.uri.path == '/rate-limit') {
          request.response
            ..statusCode = HttpStatus.tooManyRequests
            ..headers.set(HttpHeaders.retryAfterHeader, '60')
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'error': {
                  'code': 'RATE_LIMITED',
                  'message': 'Please wait before requesting another code.',
                  'details': {'retryAfterSeconds': 60},
                },
              }),
            );
        } else {
          request.response
            ..statusCode = HttpStatus.conflict
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'error': {
                  'code': 'VERSION_CONFLICT',
                  'message': 'Version mismatch',
                  'details': {'expectedVersion': 2, 'currentVersion': 5},
                },
              }),
            );
        }
        await request.response.close();
      });

      final client = ApiClient(
        baseUrl: 'http://${server.address.address}:${server.port}',
      );
      await expectLater(
        client.get('/rate-limit', options: const RequestOptions(requiresAuth: false)),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isRateLimited, 'isRateLimited', isTrue)
              .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 60)
              .having((e) => e.message, 'message', contains('60')),
        ),
      );
      await expectLater(
        client.get('/conflict', options: const RequestOptions(requiresAuth: false)),
        throwsA(
          isA<ApiException>()
              .having((e) => e.expectedVersion, 'expectedVersion', 2)
              .having((e) => e.currentVersion, 'currentVersion', 5)
              .having((e) => e.details?['currentVersion'], 'details', 5)
              .having((e) => e.message, 'message', contains('أحدث نسخة')),
        ),
      );
      await server.close(force: true);
    });

    test('does not automatically retry a timed-out mutation', () async {
      var requestCount = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        requestCount++;
      });
      final client = ApiClient(
        baseUrl: 'http://${server.address.address}:${server.port}',
      );

      await expectLater(
        client.post(
          '/bookings',
          body: const {},
          options: const RequestOptions(
            requiresAuth: false,
            timeout: Duration(milliseconds: 100),
            maxRetries: 2,
          ),
        ),
        throwsA(
          isA<ApiException>().having(
            (error) => error.isTimeout,
            'isTimeout',
            isTrue,
          ),
        ),
      );
      await server.close(force: true);
      expect(requestCount, 1);
    });

    test('applies the request timeout while reading a response body', () async {
      var requestCount = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requestCount++;
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write('{"data":');
        await request.response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 300));
        try {
          request.response.write('{"id":"1"}}');
          await request.response.close();
        } catch (_) {}
      });

      final client = ApiClient(
        baseUrl: 'http://${server.address.address}:${server.port}',
      );
      await expectLater(
        client.get(
          '/slow-body',
          options: const RequestOptions(
            requiresAuth: false,
            timeout: Duration(milliseconds: 50),
          ),
        ),
        throwsA(
          isA<ApiException>().having(
            (error) => error.isTimeout,
            'isTimeout',
            isTrue,
          ),
        ),
      );

      await server.close(force: true);
      expect(requestCount, 1);
    });
  });

  group('401 refresh and token error handling', () {
    test(
      'retries a protected request once with forceRefresh true after 401',
      () async {
        final refreshCalls = <bool>[];
        final seenTokens = <String?>[];
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        var count = 0;
        server.listen((request) async {
          count++;
          seenTokens.add(
            request.headers.value(HttpHeaders.authorizationHeader),
          );
          if (count == 1) {
            request.response
              ..statusCode = HttpStatus.unauthorized
              ..write('{}');
          } else {
            request.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..write('{}');
          }
          await request.response.close();
        });
        final client = ApiClient(
          baseUrl: 'http://${server.address.address}:${server.port}',
          authInterceptor: AuthTokenInterceptor(
            tokenProvider: ({bool forceRefresh = false}) async {
              refreshCalls.add(forceRefresh);
              return forceRefresh ? 'fresh-token' : 'stale-token';
            },
          ),
        );
        final result = await client.get('/me');
        await server.close(force: true);
        expect(result, <String, dynamic>{});
        expect(refreshCalls, [false, true]);
        expect(seenTokens, ['Bearer stale-token', 'Bearer fresh-token']);
      },
    );

    test(
      'bounds initial Firebase token retrieval by the request timeout',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        var requestCount = 0;
        server.listen((request) async {
          requestCount++;
          await request.response.close();
        });
        final client = ApiClient(
          baseUrl: 'http://${server.address.address}:${server.port}',
          authInterceptor: AuthTokenInterceptor(
            tokenProvider: ({bool forceRefresh = false}) =>
                Completer<String?>().future,
          ),
        );

        await expectLater(
          client.get(
            '/me',
            options: const RequestOptions(timeout: Duration(milliseconds: 50)),
          ),
          throwsA(
            isA<ApiException>()
                .having((error) => error.code, 'code', 'TIMEOUT')
                .having((error) => error.isTimeout, 'isTimeout', isTrue),
          ),
        );

        await server.close(force: true);
        expect(requestCount, 0);
      },
    );

    test('bounds token refresh after 401 by the request timeout', () async {
      final refreshCalls = <bool>[];
      var requestCount = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requestCount++;
        request.response
          ..statusCode = HttpStatus.unauthorized
          ..write('{}');
        await request.response.close();
      });
      final client = ApiClient(
        baseUrl: 'http://${server.address.address}:${server.port}',
        authInterceptor: AuthTokenInterceptor(
          tokenProvider: ({bool forceRefresh = false}) {
            refreshCalls.add(forceRefresh);
            return forceRefresh
                ? Completer<String?>().future
                : Future.value('stale-token');
          },
        ),
      );

      await expectLater(
        client.get(
          '/me',
          options: const RequestOptions(timeout: Duration(milliseconds: 50)),
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.code, 'code', 'TIMEOUT')
              .having((error) => error.isTimeout, 'isTimeout', isTrue),
        ),
      );

      await server.close(force: true);
      expect(refreshCalls, [false, true]);
      expect(requestCount, 1);
    });

    test(
      'does not retry a mutation after 401 without an idempotency key',
      () async {
        final refreshCalls = <bool>[];
        var requestCount = 0;
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.listen((request) async {
          requestCount++;
          request.response
            ..statusCode = HttpStatus.unauthorized
            ..write('{}');
          await request.response.close();
        });
        final client = ApiClient(
          baseUrl: 'http://${server.address.address}:${server.port}',
          authInterceptor: AuthTokenInterceptor(
            tokenProvider: ({bool forceRefresh = false}) async {
              refreshCalls.add(forceRefresh);
              return 'session-token';
            },
          ),
        );

        await expectLater(
          client.post('/bookings', body: const {}),
          throwsA(
            isA<ApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              HttpStatus.unauthorized,
            ),
          ),
        );

        await server.close(force: true);
        expect(refreshCalls, [false]);
        expect(requestCount, 1);
      },
    );

    test(
      'retries a mutation after 401 only with its original idempotency key',
      () async {
        const key = 'd59a0814-6d66-4cd7-a5cb-ed49bc0a0a7b';
        final refreshCalls = <bool>[];
        final seenKeys = <String?>[];
        final seenBodies = <Map<String, dynamic>>[];
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        var requestCount = 0;
        server.listen((request) async {
          requestCount++;
          seenKeys.add(request.headers.value('Idempotency-Key'));
          seenBodies.add(
            jsonDecode(await utf8.decoder.bind(request).join())
                as Map<String, dynamic>,
          );
          request.response
            ..statusCode = requestCount == 1
                ? HttpStatus.unauthorized
                : HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write('{}');
          await request.response.close();
        });
        final client = ApiClient(
          baseUrl: 'http://${server.address.address}:${server.port}',
          authInterceptor: AuthTokenInterceptor(
            tokenProvider: ({bool forceRefresh = false}) async {
              refreshCalls.add(forceRefresh);
              return forceRefresh ? 'fresh-token' : 'stale-token';
            },
          ),
        );

        await client.post(
          '/bookings',
          body: const {'description': 'same command'},
          options: const RequestOptions(idempotencyKey: key),
        );

        await server.close(force: true);
        expect(refreshCalls, [false, true]);
        expect(requestCount, 2);
        expect(seenKeys, [key, key]);
        expect(seenBodies, [
          {'description': 'same command'},
          {'description': 'same command'},
        ]);
      },
    );

    test(
      'maps token provider exceptions to TOKEN_ERROR instead of UNKNOWN_ERROR',
      () async {
        final client = ApiClient(
          baseUrl: 'http://127.0.0.1:59999',
          authInterceptor: AuthTokenInterceptor(
            tokenProvider: ({bool forceRefresh = false}) async {
              throw StateError('token failure');
            },
          ),
        );
        await expectLater(
          client.get('/me'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.code, 'code', 'TOKEN_ERROR'),
          ),
        );
      },
    );
  });

  group('FirebaseConfiguration missing values guard', () {
    test(
      'returns null options and false when Firebase defines are missing',
      () async {
        expect(FirebaseConfiguration.options, isNull);
        expect(await FirebaseConfiguration.initialize(), isFalse);
      },
    );
  });
}

Future<String?> _fakeTokenProvider({bool forceRefresh = false}) async {
  return 'test-firebase-token';
}
