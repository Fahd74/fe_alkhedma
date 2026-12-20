import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/auth_token_interceptor.dart';
import 'package:fe_alkhedma/features/reviews/data/api_review_repository.dart';
import 'package:fe_alkhedma/features/discovery/data/api_discovery_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Customer review appears for Provider and accepts one reply', () async {
    var activeToken = 'customer-token';
    Map<String, dynamic>? publishedReview;
    final client = ApiClient(
      baseUrl: 'https://api.example.test',
      authInterceptor: AuthTokenInterceptor(
        tokenProvider: ({bool forceRefresh = false}) async => activeToken,
      ),
      executor: (method, uri, headers, body) async {
        expect(headers['Authorization'], 'Bearer $activeToken');
        if (method == 'POST' &&
            uri.path == '/api/v1/bookings/booking-1/review') {
          expect(body, {'rating': 4, 'comment': 'وصلت الخدمة كما اتفقنا'});
          publishedReview = {
            ..._reviewJson(),
            'rating': 4,
            'comment': 'وصلت الخدمة كما اتفقنا',
          };
          return _FakeHttpClientResponse(
            HttpStatus.created,
            jsonEncode({'data': publishedReview}),
          );
        }
        if (method == 'GET' &&
            uri.path == '/api/v1/providers/provider-1/reviews') {
          return _FakeHttpClientResponse(
            HttpStatus.ok,
            jsonEncode({
              'data': [if (publishedReview != null) publishedReview],
              'pagination': {'nextCursor': null, 'hasMore': false},
            }),
          );
        }
        if (method == 'POST' && uri.path == '/api/v1/reviews/review-1/reply') {
          expect(body, {'text': 'شكرًا لثقتك'});
          publishedReview = {
            ...publishedReview!,
            'reply': {
              'text': 'شكرًا لثقتك',
              'createdAt': '2026-12-18T11:00:00Z',
            },
          };
          return _FakeHttpClientResponse(
            HttpStatus.ok,
            jsonEncode({'data': publishedReview}),
          );
        }
        fail('Unexpected ${method.toUpperCase()} ${uri.path}');
      },
    );
    final repository = ApiReviewRepository(client);
    final discoveryRepository = ApiDiscoveryRepository(
      client,
      reviewRepository: repository,
    );

    final submitted = await repository.submitReview(
      bookingId: 'booking-1',
      rating: 4,
      comment: 'وصلت الخدمة كما اتفقنا',
      idempotencyKey: 'customer-review-key',
    );
    expect(submitted.bookingId, 'booking-1');

    activeToken = 'provider-token';
    final providerPage = await discoveryRepository.listProviderReviews(
      providerId: 'provider-1',
    );
    expect(providerPage.items, hasLength(1));
    expect(providerPage.items.single.rating, 4);
    expect(providerPage.items.single.comment, 'وصلت الخدمة كما اتفقنا');

    final replied = await repository.submitProviderReply(
      reviewId: providerPage.items.single.reviewId,
      text: 'شكرًا لثقتك',
      idempotencyKey: 'provider-reply-key',
    );
    expect(replied.reply?.text, 'شكرًا لثقتك');

    final refreshedProviderPage = await discoveryRepository.listProviderReviews(
      providerId: 'provider-1',
    );
    expect(refreshedProviderPage.items.single.reply?.text, 'شكرًا لثقتك');
  });

  test('publishes a review using the frozen route and headers', () async {
    late ({
      String method,
      String path,
      String? token,
      String? key,
      Object? body,
    })
    request;
    final client = ApiClient(
      baseUrl: 'https://api.example.test',
      authInterceptor: AuthTokenInterceptor(
        tokenProvider: ({bool forceRefresh = false}) async => 'test-token',
      ),
      executor: (method, uri, headers, body) async {
        request = (
          method: method,
          path: uri.path,
          token: headers['Authorization'],
          key: headers['Idempotency-Key'],
          body: body,
        );
        return _FakeHttpClientResponse(
          HttpStatus.created,
          jsonEncode({'data': _reviewJson()}),
        );
      },
    );
    const key = '5d6c6f24-d5b7-45a7-98c1-f54c65000001';

    final review = await ApiReviewRepository(client).submitReview(
      bookingId: 'booking-1',
      rating: 5,
      comment: 'خدمة ممتازة',
      idempotencyKey: key,
    );

    expect(request.method, 'POST');
    expect(request.path, '/api/v1/bookings/booking-1/review');
    expect(request.token, 'Bearer test-token');
    expect(request.key, key);
    expect(request.body, {'rating': 5, 'comment': 'خدمة ممتازة'});
    expect(review.reviewId, 'review-1');
    expect(review.comment, 'خدمة ممتازة');
  });

  test('publishes a provider reply and parses the response envelope', () async {
    late String path;
    late String? key;
    final client = ApiClient(
      baseUrl: 'https://api.example.test',
      authInterceptor: AuthTokenInterceptor(
        tokenProvider: ({bool forceRefresh = false}) async => 'test-token',
      ),
      executor: (method, uri, headers, body) async {
        path = uri.path;
        key = headers['Idempotency-Key'];
        return _FakeHttpClientResponse(
          HttpStatus.ok,
          jsonEncode({'data': _reviewJson(withReply: true)}),
        );
      },
    );

    final review = await ApiReviewRepository(client).submitProviderReply(
      reviewId: 'review-1',
      text: 'شكرًا لتقييمك',
      idempotencyKey: '5d6c6f24-d5b7-45a7-98c1-f54c65000002',
    );

    expect(path, '/api/v1/reviews/review-1/reply');
    expect(key, '5d6c6f24-d5b7-45a7-98c1-f54c65000002');
    expect(review.reply?.text, 'شكرًا');
  });

  test('rejects invalid review content before issuing a request', () async {
    final client = ApiClient(baseUrl: 'https://127.0.0.1');
    final repository = ApiReviewRepository(client);

    await expectLater(
      repository.submitReview(
        bookingId: 'booking-1',
        rating: 0,
        comment: null,
        idempotencyKey: 'unused',
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.submitReview(
        bookingId: 'booking-1',
        rating: 5,
        comment: 'أ' * 1001,
        idempotencyKey: 'unused',
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.submitProviderReply(
        reviewId: 'review-1',
        text: '',
        idempotencyKey: 'unused',
      ),
      throwsArgumentError,
    );
  });
}

Map<String, dynamic> _reviewJson({bool withReply = false}) => {
  'reviewId': 'review-1',
  'bookingId': 'booking-1',
  'providerId': 'provider-1',
  'customerDisplayName': 'عميلة',
  'rating': 5,
  'comment': 'خدمة ممتازة',
  'createdAt': '2026-12-18T10:00:00Z',
  if (withReply)
    'reply': {'text': 'شكرًا', 'createdAt': '2026-12-18T11:00:00Z'},
};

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

