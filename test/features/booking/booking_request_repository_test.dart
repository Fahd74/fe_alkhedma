import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/booking/data/booking_request_repository.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('creates a booking with the contract payload and stable idempotency key', () async {
    final remote = _FakeRemote();
    final repository = BookingRequestRepository(remote);
    final draft = BookingRequestDraft(
      providerId: 'provider-1',
      providerServiceId: 'provider-1',
      problemDescription: 'إصلاح عطل',
      initialOfferEgp: '300',
      requestedAppointmentAt: DateTime(2026, 12, 20, 9),
    );

    final result = await repository.create(
      draft: draft,
      idempotencyKey: 'key-1',
    );

    expect(result.bookingId, 'booking-1');
    expect(remote.lastOptions?.idempotencyKey, 'key-1');
    expect(remote.lastOptions?.requiresAuth, isTrue);
    expect(remote.lastBody['initialOffer'], {'amountPiastres': 30000});
    expect(remote.lastBody['mediaAssetIds'], isNull);
  });

  test('rejects an empty idempotency key before making a request', () async {
    final remote = _FakeRemote();
    final repository = BookingRequestRepository(remote);

    await expectLater(
      repository.create(
        draft: const BookingRequestDraft(
          providerId: 'provider-1',
          providerServiceId: 'provider-1',
        ),
        idempotencyKey: ' ',
      ),
      throwsA(isA<Exception>()),
    );
    expect(remote.calls, 0);
  });
}

class _FakeRemote implements BookingRequestRemoteDataSource {
  int calls = 0;
  Map<String, dynamic> lastBody = const {};
  RequestOptions? lastOptions;

  @override
  Future<Map<String, dynamic>> create(
    Map<String, dynamic> body, {
    required RequestOptions options,
  }) async {
    calls++;
    lastBody = body;
    lastOptions = options;
    return const {'bookingId': 'booking-1', 'status': 'pending', 'version': 1};
  }
}
