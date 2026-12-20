import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/network/auth_token_interceptor.dart';
import 'package:fe_alkhedma/features/discovery/data/api_discovery_repository.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeResponse(this.statusCode, this.body);

  @override
  final int statusCode;
  final String body;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream.value(utf8.encode(body)).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('discovery models parsing', () {
    test('card with omitted photo and null rating', () {
      final card = ProviderCardData.fromJson({
        'providerId': 'provider-1',
        'providerName': 'Ahmed Ali',
        'serviceCategory': {'id': 'cat-plumbing', 'name': 'Plumbing'},
        'startingPricePiastres': 30000,
        'reviewCount': 0,
        'hasReviews': false,
      });
      expect(card.profilePictureMediaAssetId, isNull);
      expect(card.averageRating, isNull);
      expect(card.hasReviews, isFalse);
    });

    test('details with omitted bio and experience', () {
      final details = ProviderDetailsData.fromJson({
        'providerId': 'provider-1',
        'providerName': 'Ahmed Ali',
        'service': {
          'serviceCategoryId': 'cat-plumbing',
          'startingPricePiastres': 30000,
        },
        'governorates': [
          {'id': 'gov-cairo', 'name': 'Cairo'},
        ],
        'workingDays': [
          {
            'weekday': 1,
            'periods': [
              {'startTime': '09:00', 'endTime': '17:00'},
            ],
          },
        ],
        'reviewCount': 0,
        'hasReviews': false,
      });
      expect(details.bio, isNull);
      expect(details.yearsOfExperience, isNull);
      expect(details.workingDays.single.periods.single.startTime, '09:00');
    });
  });

  group('ApiDiscoveryRepository contract', () {
    test('search sends approved filters only and parses envelope', () async {
      Uri? capturedUri;
      final repository = ApiDiscoveryRepository(
        ApiClient(
          baseUrl: 'https://api.example.test',
          authInterceptor: AuthTokenInterceptor(
            tokenProvider: ({bool forceRefresh = false}) async => 'test-token',
          ),
          executor: (method, uri, headers, body) async {
            capturedUri = uri;
            return _FakeResponse(
              200,
              jsonEncode({
                'data': [
                  {
                    'providerId': 'provider-1',
                    'providerName': 'Ahmed Ali',
                    'serviceCategory': {
                      'id': 'cat-plumbing',
                      'name': 'Plumbing',
                    },
                    'startingPricePiastres': 30000,
                    'averageRating': 4.5,
                    'reviewCount': 10,
                    'hasReviews': true,
                  },
                ],
                'pagination': {'nextCursor': 'cursor-2', 'hasMore': true},
                'meta': {'requestId': 'req-1'},
              }),
            );
          },
        ),
      );

      final page = await repository.searchProviders(
        governorateId: 'gov-cairo',
        serviceCategoryId: 'cat-plumbing',
        name: 'محمد',
        sortBy: DiscoverySort.startingPrice,
      );

      expect(capturedUri!.path, '/api/v1/discovery/providers');
      expect(capturedUri!.queryParameters, {
        'governorateId': 'gov-cairo',
        'serviceCategoryId': 'cat-plumbing',
        'name': 'محمد',
        'sortBy': 'startingPrice',
        'limit': '20',
      });
      expect(page.items.single.providerName, 'Ahmed Ali');
      expect(page.nextCursor, 'cursor-2');
      expect(page.hasMore, isTrue);
    });

    test('unknown governorate surfaces typed 422', () async {
      final repository = ApiDiscoveryRepository(
        ApiClient(
          baseUrl: 'https://api.example.test',
          authInterceptor: AuthTokenInterceptor(
            tokenProvider: ({bool forceRefresh = false}) async => 'test-token',
          ),
          executor: (method, uri, headers, body) async => _FakeResponse(
            422,
            jsonEncode({
              'error': {
                'code': 'unknown_reference',
                'message': 'Unknown governorate',
              },
            }),
          ),
        ),
      );
      await expectLater(
        repository.searchProviders(governorateId: 'gov-nope'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 422)
              .having((error) => error.isValidationError, 'validation', true),
        ),
      );
    });

    test('default address reads governorate from profile', () async {
      final repository = ApiDiscoveryRepository(
        ApiClient(
          baseUrl: 'https://api.example.test',
          authInterceptor: AuthTokenInterceptor(
            tokenProvider: ({bool forceRefresh = false}) async => 'test-token',
          ),
          executor: (method, uri, headers, body) async {
            expect(uri.path, '/api/v1/accounts/me/profile');
            return _FakeResponse(
              200,
              jsonEncode({
                'data': {
                  'defaultAddress': {
                    'governorateId': 'gov-cairo',
                    'cityArea': 'Nasr City',
                    'street': 'Example Street',
                    'buildingNumber': '12',
                  },
                },
              }),
            );
          },
        ),
      );
      final address = await repository.loadDefaultAddress();
      expect(address!.governorateId, 'gov-cairo');
      expect(address.cityArea, 'Nasr City');
    });

    test('picture resolution failure returns null placeholder', () async {
      final repository = ApiDiscoveryRepository(
        ApiClient(
          baseUrl: 'https://api.example.test',
          authInterceptor: AuthTokenInterceptor(
            tokenProvider: ({bool forceRefresh = false}) async => 'test-token',
          ),
          executor: (method, uri, headers, body) async =>
              _FakeResponse(404, '{}'),
        ),
      );
      expect(await repository.resolveProfilePictureUrl('asset-1'), isNull);
      expect(await repository.resolveProfilePictureUrl(null), isNull);
    });
  });
}
