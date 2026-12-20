import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/features/media/data/media_repository.dart';
import 'package:fe_alkhedma/features/media/domain/media_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final client = ApiClient(baseUrl: 'https://example.invalid');

  test('rejects an empty or oversized image before requesting a session', () async {
    final repository = MediaRepository(client);

    await expectLater(
      repository.upload(
        purpose: MediaPurpose.bookingRequest,
        contentType: MediaContentType.jpeg,
        bytes: const [],
      ),
      throwsA(isA<ApiException>().having(
        (error) => error.code,
        'code',
        'MEDIA_SIZE_INVALID',
      )),
    );

    await expectLater(
      repository.upload(
        purpose: MediaPurpose.bookingRequest,
        contentType: MediaContentType.jpeg,
        bytes: List<int>.filled(MediaRepository.maxSourceBytes + 1, 0),
      ),
      throwsA(isA<ApiException>().having(
        (error) => error.code,
        'code',
        'MEDIA_SIZE_INVALID',
      )),
    );
  });

  test('requires a booking ID for clarification media', () async {
    final repository = MediaRepository(client);

    await expectLater(
      repository.upload(
        purpose: MediaPurpose.bookingClarificationRequest,
        contentType: MediaContentType.png,
        bytes: const [1, 2, 3],
      ),
      throwsA(isA<ApiException>().having(
        (error) => error.code,
        'code',
        'MEDIA_BOOKING_REQUIRED',
      )),
    );
  });
}
