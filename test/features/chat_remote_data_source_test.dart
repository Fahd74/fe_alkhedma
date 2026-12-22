import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/auth_token_interceptor.dart';
import 'package:fe_alkhedma/features/chat/data/chat_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'sends the frozen text command with auth and idempotency headers',
    () async {
      late ({String path, String? auth, String? key, String body}) request;
      final responseBody = jsonEncode({
        'data': {
          'messageId': 'message-1',
          'senderRole': 'customer',
          'text': 'سأكون متاحًا في الموعد.',
          'createdAt': '2026-12-17T10:00:00Z',
        },
        'meta': {'requestId': 'request-1'},
      });
      final client = ApiClient(
        baseUrl: 'https://api.example.test',
        authInterceptor: AuthTokenInterceptor(
          tokenProvider: ({bool forceRefresh = false}) async => 'test-token',
        ),
        executor: (method, uri, headers, body) async {
          request = (
            path: uri.path,
            auth: headers['Authorization'],
            key: headers['Idempotency-Key'],
            body: jsonEncode(body),
          );
          return _FakeHttpClientResponse(HttpStatus.created, responseBody);
        },
      );
      const key = '5d6c6f24-d5b7-45a7-98c1-f54c65000001';
      final message = await ApiChatMessageRemoteDataSource(client).sendMessage(
        bookingId: 'booking-1',
        text: 'سأكون متاحًا في الموعد.',
        idempotencyKey: key,
      );

      expect(request.path, '/api/v1/bookings/booking-1/chat/messages');
      expect(request.auth, 'Bearer test-token');
      expect(request.key, key);
      expect(jsonDecode(request.body), {'text': 'سأكون متاحًا في الموعد.'});
      expect(message.messageId, 'message-1');
      expect(message.createdAt, DateTime.utc(2026, 12, 17, 10));
    },
  );

  test(
    'rejects an empty or over-limit text before issuing a request',
    () async {
      final client = ApiClient(baseUrl: 'https://127.0.0.1');
      final source = ApiChatMessageRemoteDataSource(client);

      await expectLater(
        source.sendMessage(
          bookingId: 'booking-1',
          text: '',
          idempotencyKey: 'unused',
        ),
        throwsArgumentError,
      );
      await expectLater(
        source.sendMessage(
          bookingId: 'booking-1',
          text: 'أ' * 1001,
          idempotencyKey: 'unused',
        ),
        throwsArgumentError,
      );
    },
  );
  group('fetchMessagesPage', () {
    test('sends limit and cursor and parses page and pagination', () async {
      late Uri uri;
      final source = ApiChatMessageRemoteDataSource(
        _client(
          jsonEncode({
            'data': [_messageJson('message-2'), _messageJson('message-1')],
            'pagination': {'nextCursor': 'cursor-2', 'hasMore': true},
          }),
          (u) => uri = u,
        ),
      );

      final page = await source.fetchMessagesPage(
        bookingId: 'booking-1',
        limit: 20,
        cursor: 'cursor-1',
      );

      expect(uri.path, '/api/v1/bookings/booking-1/chat/messages');
      expect(uri.queryParameters, {'limit': '20', 'cursor': 'cursor-1'});
      expect(page.messages.map((m) => m.messageId), ['message-2', 'message-1']);
      expect(page.nextCursor, 'cursor-2');
      expect(page.hasMore, isTrue);
    });

    test('clamps limit to 1..50 and omits an empty cursor', () async {
      final uris = <Uri>[];
      final source = ApiChatMessageRemoteDataSource(
        _client(
          jsonEncode({
            'data': <dynamic>[],
            'pagination': {'nextCursor': null, 'hasMore': false},
          }),
          uris.add,
        ),
      );

      await source.fetchMessagesPage(bookingId: 'booking-1', limit: 100);
      await source.fetchMessagesPage(
        bookingId: 'booking-1',
        limit: 0,
        cursor: '',
      );

      expect(uris[0].queryParameters, {'limit': '50'});
      expect(uris[1].queryParameters, {'limit': '1'});
    });

    test('hasMore false normalizes a stray cursor to null', () async {
      final source = ApiChatMessageRemoteDataSource(
        _client(
          jsonEncode({
            'data': [_messageJson('message-1')],
            'pagination': {'nextCursor': 'stray', 'hasMore': false},
          }),
          (_) {},
        ),
      );

      final page = await source.fetchMessagesPage(bookingId: 'booking-1');
      expect(page.hasMore, isFalse);
      expect(page.nextCursor, isNull);
    });

    test('malformed payloads throw FormatException, never TypeError', () async {
      final bodies = <String, Object?>{
        'item is not a map': {
          'data': [42],
          'pagination': {'nextCursor': null, 'hasMore': false},
        },
        'data is not a list': {
          'data': {'messageId': 'message-1'},
          'pagination': {'nextCursor': null, 'hasMore': false},
        },
        'pagination missing': {
          'data': [_messageJson('message-1')],
        },
        'pagination is not a map': {
          'data': [_messageJson('message-1')],
          'pagination': ['cursor-1'],
        },
        'nextCursor is not a string': {
          'data': [_messageJson('message-1')],
          'pagination': {'nextCursor': 7, 'hasMore': true},
        },
        'hasMore is not a bool': {
          'data': [_messageJson('message-1')],
          'pagination': {'nextCursor': 'cursor-1', 'hasMore': 'yes'},
        },
        'hasMore without cursor': {
          'data': [_messageJson('message-1')],
          'pagination': {'nextCursor': null, 'hasMore': true},
        },
        'hasMore with empty cursor': {
          'data': [_messageJson('message-1')],
          'pagination': {'nextCursor': '', 'hasMore': true},
        },
        'message fields invalid': {
          'data': [
            {'messageId': 'message-1'},
          ],
          'pagination': {'nextCursor': null, 'hasMore': false},
        },
      };
      for (final entry in bodies.entries) {
        final source = ApiChatMessageRemoteDataSource(
          _client(jsonEncode(entry.value), (_) {}),
        );
        await expectLater(
          source.fetchMessagesPage(bookingId: 'booking-1'),
          throwsFormatException,
          reason: entry.key,
        );
      }
    });
  });
}

Map<String, dynamic> _messageJson(String id) => {
  'messageId': id,
  'senderRole': 'provider',
  'text': 'رسالة',
  'createdAt': '2026-12-17T10:00:00Z',
};

ApiClient _client(String body, void Function(Uri uri) onUri) => ApiClient(
  baseUrl: 'https://api.example.test',
  authInterceptor: AuthTokenInterceptor(
    tokenProvider: ({bool forceRefresh = false}) async => 'test-token',
  ),
  executor: (method, uri, headers, requestBody) async {
    onUri(uri);
    return _FakeHttpClientResponse(HttpStatus.ok, body);
  },
);

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpClientResponse(this.statusCode, String body)
    : _body = Stream.value(utf8.encode(body));

  @override
  final int statusCode;
  final Stream<List<int>> _body;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _body.listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
