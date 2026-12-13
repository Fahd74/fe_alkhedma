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
        headers: {'Accept': 'application/json'},
        requiresAuth: true,
      );

      expect(headers['Authorization'], 'Bearer test-firebase-token');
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
  });

  group('PaginatedResponse & RequestOptions', () {
    test('parses items and cursor metadata accurately', () {
      final page = PaginatedResponse<String>.fromJson(
        {
          'items': [
            {'id': '1'},
            {'id': '2'},
          ],
          'next_cursor': 'cursor_abc',
          'has_more': true,
        },
        (item) => item['id'] as String,
      );

      expect(page.items, ['1', '2']);
      expect(page.nextCursor, 'cursor_abc');
      expect(page.hasMore, isTrue);
    });

    test('generates non-empty idempotency keys', () {
      final key1 = RequestOptions.generateIdempotencyKey();
      expect(key1.startsWith('idem-'), isTrue);
    });
  });
}

Future<String?> _fakeTokenProvider({bool forceRefresh = false}) async {
  return 'test-firebase-token';
}
