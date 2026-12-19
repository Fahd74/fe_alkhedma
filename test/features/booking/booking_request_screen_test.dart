import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_repository.dart';
import 'package:fe_alkhedma/features/booking/data/booking_request_repository.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_request.dart';
import 'package:fe_alkhedma/features/booking/presentation/booking_request_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders Arabic booking form and blocks empty submission', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        home: BookingRequestScreen(
          providerId: 'provider-1',
          providerServiceId: 'provider-1',
          providerName: 'مقدم الخدمة',
          serviceName: 'سباكة',
          ownerUid: 'customer-1',
          repository: BookingRequestRepository(_FakeRemote()),
          draftPersistence: _FakeDraftPersistence(),
        ),
      ),
    );

    expect(find.text('طلب خدمة'), findsOneWidget);
    expect(find.text('وصف المشكلة'), findsOneWidget);

    final submitButton = find.text('إرسال طلب الحجز');
    await tester.scrollUntilVisible(
      submitButton,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(submitButton, findsOneWidget);

    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('وصف المشكلة'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('اكتبي وصف المشكلة.'), findsOneWidget);
  });
}

class _FakeRemote implements BookingRequestRemoteDataSource {
  @override
  Future<Map<String, dynamic>> create(
    Map<String, dynamic> body, {
    required RequestOptions options,
  }) async => const {'bookingId': 'booking-1', 'status': 'pending', 'version': 1};
}

class _FakeDraftPersistence implements BookingDraftPersistence {
  @override
  Future<void> save({
    required String ownerUid,
    required String draftId,
    required BookingRequestDraft draft,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) async {}

  @override
  Future<StoredBookingDraft?> loadLatest({
    required String ownerUid,
    required String providerId,
  }) async => null;
}