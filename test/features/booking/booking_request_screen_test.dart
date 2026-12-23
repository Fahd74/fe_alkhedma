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
          pickImage: () async => 'media-1',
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
    expect(find.text('إضافة صورة واحدة اختيارية'), findsOneWidget);

    await tester.tap(find.text('إضافة صورة واحدة اختيارية'));
    await tester.pump();
    expect(find.text('تمت إضافة صورة واحدة'), findsOneWidget);

    await tester.tap(submitButton);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('اكتبي وصف المشكلة.'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('اكتبي وصف المشكلة.'), findsOneWidget);
  });

  testWidgets('restores a saved draft into the form without submitting', (
    tester,
  ) async {
    final savedDraft = BookingRequestDraft(
      providerId: 'provider-1',
      providerServiceId: 'service-1',
      problemDescription: 'تسريب في المطبخ',
      initialOfferEgp: '350',
      initialOfferNote: 'بعد المعاينة',
    );
    final persistence = _FakeDraftPersistence(
      stored: StoredBookingDraft(draftId: 'draft-1', draft: savedDraft),
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        home: BookingRequestScreen(
          providerId: 'provider-1',
          providerServiceId: 'service-1',
          providerName: 'مقدم الخدمة',
          serviceName: 'سباكة',
          ownerUid: 'customer-1',
          repository: BookingRequestRepository(_FakeRemote()),
          draftPersistence: persistence,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'تسريب في المطبخ',
    );
    expect(find.text('350'), findsOneWidget);
    expect(find.text('بعد المعاينة'), findsOneWidget);
    expect(persistence.loadCalls, 1);
  });
}

class _FakeRemote implements BookingRequestRemoteDataSource {
  @override
  Future<Map<String, dynamic>> create(
    Map<String, dynamic> body, {
    required RequestOptions options,
  }) async => const {
    'bookingId': 'booking-1',
    'status': 'pending',
    'version': 1,
  };
}

class _FakeDraftPersistence implements BookingDraftPersistence {
  _FakeDraftPersistence({this.stored});

  final StoredBookingDraft? stored;
  int loadCalls = 0;

  @override
  Future<void> save({
    required String ownerUid,
    required String draftId,
    required BookingRequestDraft draft,
    required DateTime createdAt,
    required DateTime updatedAt,
    String? idempotencyKey,
    DateTime? firstAttemptAt,
  }) async {}

  @override
  Future<StoredBookingDraft?> loadLatest({
    required String ownerUid,
    required String providerId,
  }) async {
    loadCalls += 1;
    return stored;
  }

  @override
  Future<void> delete({
    required String ownerUid,
    required String draftId,
  }) async {}
}
