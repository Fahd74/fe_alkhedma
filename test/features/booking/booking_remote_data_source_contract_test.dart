import 'dart:convert';
import 'dart:io';

import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/auth_token_interceptor.dart';
import 'package:fe_alkhedma/features/booking/data/booking_remote_data_source.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_models.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String?> _testToken({bool forceRefresh = false}) async =>
    'contract-test-token';

void main() {
  late HttpServer server;
  late BookingRemoteDataSource source;
  late List<String> requests;
  late String? postedKey;
  late String? postedBody;
  late Object? serverError;

  const booking = {
    'bookingId': 'booking-1',
    'customerId': 'customer-1',
    'providerId': 'provider-1',
    'providerServiceId': 'service-1',
    'status': 'completed',
    'hasReview': true,
    'version': 3,
    'problemDescription': 'تسريب في المطبخ',
    'serviceAddress': {
      'governorateId': 'cairo',
      'cityArea': 'مدينة نصر',
      'street': 'شارع النصر',
      'buildingNumber': '12',
    },
    'startingPricePiastres': 30000,
    'latestProposedPricePiastres': 42000,
    'serviceCategory': {'id': 'plumbing', 'name': 'سباكة'},
    'requestedAppointmentAt': '2026-12-22T10:30:00Z',
    'createdAt': '2026-12-18T10:00:00Z',
    'updatedAt': '2026-12-19T10:00:00Z',
    'latestActivityAt': '2026-12-19T10:00:00Z',
  };

  setUp(() async {
    requests = [];
    postedKey = null;
    postedBody = null;
    serverError = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      try {
        final body = request.method == 'POST'
            ? await utf8.decoder.bind(request).join()
            : null;
        if (request.method == 'POST') {
          if (request.uri.path.endsWith('/offers')) postedBody = body;
        }
        requests.add('${request.method} ${request.uri.path}');
        if (request.uri.path.endsWith('/active') && request.method == 'GET') {
          await _send(request, 200, {
            'data': [booking],
            'meta': {'requestId': 'req-active'},
            'pagination': {'nextCursor': 'cursor-2', 'hasMore': true},
          });
        } else if (request.uri.path.endsWith('/offers') &&
            request.method == 'POST') {
          postedKey = request.headers.value('Idempotency-Key');
          await _send(request, 201, {
            'data': {
              'offerId': 'offer-2',
              'senderRole': 'provider',
              'amountPiastres': 42000,
              'note': 'شامل قطع الغيار',
              'status': 'pending',
              'createdAt': '2026-12-19T11:00:00Z',
            },
            'meta': {'requestId': 'req-1'},
          });
        } else if (request.uri.path.endsWith('/offers')) {
          await _send(request, 200, {
            'data': [
              {
                'offerId': 'offer-1',
                'senderRole': 'customer',
                'amountPiastres': 35000,
                'status': 'superseded',
                'createdAt': '2026-12-18T10:00:00Z',
              },
              {
                'offerId': 'offer-2',
                'senderRole': 'provider',
                'amountPiastres': 42000,
                'note': 'شامل قطع الغيار',
                'status': 'pending',
                'createdAt': '2026-12-19T11:00:00Z',
              },
            ],
            'meta': {'requestId': 'req-2'},
            'pagination': {'nextCursor': null, 'hasMore': false},
          });
        } else if (request.uri.path.endsWith('/appointment-proposals')) {
          await _send(request, 200, {
            'data': [
              {
                'proposalId': 'proposal-1',
                'proposedByRole': 'provider',
                'appointmentAt': '2026-12-23T12:00:00Z',
                'status': 'pending',
                'createdAt': '2026-12-19T11:00:00Z',
              },
            ],
            'meta': {'requestId': 'req-3'},
            'pagination': {'nextCursor': null, 'hasMore': false},
          });
        } else if (request.uri.path.endsWith('/clarifications')) {
          await _send(request, 200, {
            'data': [
              {
                'clarificationId': 'clarification-1',
                'text': 'هل يشمل السعر الخامات؟',
                'mediaAssetIds': [],
                'status': 'open',
                'createdAt': '2026-12-19T11:00:00Z',
              },
            ],
            'meta': {'requestId': 'req-4'},
            'pagination': {'nextCursor': null, 'hasMore': false},
          });
        } else if (request.uri.path.endsWith('/party-display/batch')) {
          await _send(request, 200, {
            'data': [
              {
                'bookingId': 'booking-1',
                'counterpartDisplayName': 'أحمد علي',
                'counterpartProfilePictureMediaAssetId': null,
              },
            ],
            'meta': {'requestId': 'req-5'},
          });
        } else {
          await _send(request, 200, {
            'data': booking,
            'meta': {'requestId': 'req-6'},
          });
        }
      } catch (error) {
        serverError = error;
        rethrow;
      }
    });
    source = BookingRemoteDataSource(
      ApiClient(
        baseUrl: 'http://${server.address.address}:${server.port}',
        authInterceptor: const AuthTokenInterceptor(tokenProvider: _testToken),
      ),
    );
  });

  tearDown(() => server.close(force: true));

  test('loads the authenticated active-booking list contract', () async {
    final result = await source.getActiveBookings();

    expect(result.items, hasLength(1));
    expect(result.items.single.id, 'booking-1');
    expect(result.items.single.counterpartDisplayName, 'أحمد علي');
    expect(result.items.single.serviceCategory, 'سباكة');
    expect(result.items.single.currentPricePiastres, 42000);
    expect(result.items.single.hasReview, isTrue);
    expect(result.hasMore, isTrue);
    expect(result.nextCursor, 'cursor-2');
    expect(requests, contains('GET /api/v1/bookings/me/active'));
    expect(requests, contains('POST /api/v1/bookings/party-display/batch'));
  });

  test(
    'parses real booking and reply resources from the API envelopes',
    () async {
      final result = await source.getBookingDetails('booking-1');

      expect(result.id, 'booking-1');
      expect(result.problemSummary, 'تسريب في المطبخ');
      expect(result.startingPricePiastres, 30000);
      expect(result.currentPricePiastres, 42000);
      expect(result.requestedAppointment, DateTime.utc(2026, 12, 22, 10, 30));
      expect(result.counterpartDisplayName, 'أحمد علي');
      expect(result.hasReview, isTrue);
      expect(result.offers.last.note, 'شامل قطع الغيار');
      expect(result.offers.last.amountPiastres, 42000);
      expect(result.appointmentProposals.single.id, 'proposal-1');
      expect(
        result.appointmentProposals.single.proposedAt,
        DateTime.utc(2026, 12, 23, 12),
      );
      expect(result.clarifications.single.text, 'هل يشمل السعر الخامات؟');
    },
  );

  test(
    'reloads booking after an Offer response and preserves its idempotency key',
    () async {
      const key = '11111111-1111-4111-8111-111111111111';
      late final Booking result;
      try {
        result = await source.submitCounterOffer(
          bookingId: 'booking-1',
          amountPiastres: 42000,
          expectedVersion: 3,
          idempotencyKey: key,
          note: 'شامل قطع الغيار',
        );
      } catch (error) {
        // Preserve the request sequence on failure to make contract regressions clear.
        fail('$error; requests=$requests; serverError=$serverError');
      }

      expect(postedKey, key);
      expect(jsonDecode(postedBody!)['note'], 'شامل قطع الغيار');
      expect(result.id, 'booking-1');
      expect(result.offers, hasLength(2));
      expect(requests.first, 'POST /api/v1/bookings/booking-1/offers');
      expect(requests, contains('GET /api/v1/bookings/booking-1'));
    },
  );
}

Future<void> _send(
  HttpRequest request,
  int status,
  Map<String, Object?> body,
) async {
  request.response
    ..statusCode = status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(body));
  await request.response.close();
}
