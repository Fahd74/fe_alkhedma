import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/features/booking/application/booking_cubit.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_models.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_repository.dart';
import 'package:fe_alkhedma/features/booking/presentation/booking_details_screen.dart';
import 'package:fe_alkhedma/features/booking/presentation/provider_booking_inbox_screen.dart';

class _FakeBookingRepository implements BookingRepository {
  _FakeBookingRepository({required this.initialBooking});

  Booking initialBooking;
  bool throwVersionConflictOnNextMutation = false;
  bool conflictHasOccurred = false;
  Booking? bookingAfterConflict;
  bool throwClarificationFailure = false;

  @override
  Future<List<Booking>> getProviderBookingRequests({String? cursor}) async {
    return [
      initialBooking,
      initialBooking.copyWith(
        id: 'bk-accepted-hidden',
        status: BookingStatus.accepted,
      ),
    ];
  }

  @override
  Future<List<Booking>> getProviderScheduleForMonth({
    required int year,
    required int month,
    String? cursor,
  }) async {
    return [initialBooking];
  }

  @override
  Future<List<Booking>> getBookingHistory({
    BookingStatus? statusFilter,
    String? cursor,
  }) async {
    return const [];
  }

  @override
  Future<Booking> getBookingDetails(String bookingId) async {
    return conflictHasOccurred
        ? bookingAfterConflict ?? initialBooking
        : initialBooking;
  }

  @override
  Future<Booking> acceptPriceOffer({
    required String bookingId,
    required String offerId,
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    if (throwVersionConflictOnNextMutation) {
      conflictHasOccurred = true;
      throw const ApiException(
        message: 'Version conflict',
        statusCode: 409,
        code: 'VERSION_CONFLICT',
      );
    }
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      isPriceAgreed: true,
    );
    return initialBooking;
  }

  @override
  Future<Booking> submitCounterOffer({
    required String bookingId,
    required int amountPiastres,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) async {
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      currentPricePiastres: amountPiastres,
      isPriceAgreed: false,
    );
    return initialBooking;
  }

  @override
  Future<Booking> proposeAppointment({
    required String bookingId,
    required DateTime proposedAt,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) async {
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      requestedAppointment: proposedAt,
    );
    return initialBooking;
  }

  @override
  Future<Booking> respondToAppointmentProposal({
    required String bookingId,
    required String proposalId,
    required bool accept,
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    initialBooking = initialBooking.copyWith(version: expectedVersion + 1);
    return initialBooking;
  }

  @override
  Future<Booking> requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaAssetIds = const [],
  }) async {
    if (throwClarificationFailure) {
      throw const ApiException(
        message: 'تعذر إرسال طلب التوضيح',
        statusCode: 500,
        code: 'SERVER_ERROR',
      );
    }
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      status: BookingStatus.clarification,
    );
    return initialBooking;
  }

  @override
  Future<Booking> respondToClarification({
    required String bookingId,
    required String clarificationId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaIds = const [],
  }) async {
    initialBooking = initialBooking.copyWith(version: expectedVersion + 1);
    return initialBooking;
  }

  @override
  Future<Booking> rejectBooking({
    required String bookingId,
    required BookingRejectionReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) async {
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      status: BookingStatus.rejected,
    );
    return initialBooking;
  }

  @override
  Future<Booking> cancelBooking({
    required String bookingId,
    required BookingCancellationReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) async {
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      status: BookingStatus.cancelled,
    );
    return initialBooking;
  }

  @override
  Future<Booking> transitionExecutionStatus({
    required String bookingId,
    required BookingStatus targetStatus,
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      status: targetStatus,
    );
    return initialBooking;
  }
}

void main() {
  Booking sampleBooking({
    BookingStatus status = BookingStatus.pending,
    bool isPriceAgreed = false,
    bool isAppointmentAgreed = false,
  }) {
    final now = DateTime.now().add(const Duration(days: 2));
    return Booking(
      id: 'bk-101',
      version: 1,
      status: status,
      serviceCategory: 'سباكة منزلية',
      customerName: 'أحمد محمود',
      providerName: 'مقدم الخدمة',
      problemSummary: 'تسريب مياه أسفل حوض المطبخ',
      startingPricePiastres: 30000,
      currentPricePiastres: 45000,
      isPriceAgreed: isPriceAgreed,
      isAppointmentAgreed: isAppointmentAgreed,
      requestedAppointment: now,
      updatedAt: now,
      offers: [
        PriceOffer(
          id: 'off-1',
          senderRole: 'CUSTOMER',
          amountPiastres: 45000,
          createdAt: now,
          status: 'PENDING',
        ),
      ],
    );
  }

  testWidgets('Inbox displays pending/clarification only and hides accepted', (
    tester,
  ) async {
    final repo = _FakeBookingRepository(initialBooking: sampleBooking());
    final cubit = BookingCubit(repo);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const ProviderBookingInboxScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('أحمد محمود'), findsOneWidget);
    expect(find.text('قيد المراجعة'), findsOneWidget);
    expect(find.text('مقبول'), findsNothing);
  });

  testWidgets(
    'Accepting price alone shows notice that appointment is required',
    (tester) async {
      final booking = sampleBooking(
        isPriceAgreed: true,
        isAppointmentAgreed: false,
      );
      final repo = _FakeBookingRepository(initialBooking: booking);
      final cubit = BookingCubit(repo)..openBookingDetails(booking);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit,
            child: const BookingDetailsScreen(bookingId: 'bk-101'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('تم قبول السعر فقط — يلزم الاتفاق على الموعد لاعتماد الحجز.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('409 VERSION_CONFLICT surfaces review banner on details screen', (
    tester,
  ) async {
    final booking = sampleBooking();
    final repo = _FakeBookingRepository(initialBooking: booking)
      ..throwVersionConflictOnNextMutation = true
      ..bookingAfterConflict = booking.copyWith(
        version: booking.version + 1,
        status: BookingStatus.clarification,
      );
    final cubit = BookingCubit(repo)..openBookingDetails(booking);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const BookingDetailsScreen(bookingId: 'bk-101'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('قبول العرض'));
    await tester.pumpAndSettle();

    expect(find.textContaining('VERSION_CONFLICT'), findsNothing);
    expect(find.textContaining('تم تحديث الحجز من طرف آخر'), findsOneWidget);
    expect(find.textContaining('النسخة المحفوظة: v1'), findsOneWidget);
    expect(find.textContaining('النسخة الحالية: v2'), findsOneWidget);
    expect(find.textContaining('بحاجة إلى توضيح'), findsOneWidget);
  });

  testWidgets('successful clarification clears the composer state', (
    tester,
  ) async {
    final booking = sampleBooking();
    final repo = _FakeBookingRepository(initialBooking: booking);
    final cubit = BookingCubit(repo)..openBookingDetails(booking);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const BookingDetailsScreen(bookingId: 'bk-101'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'نص الاستفسار',
    );
    await tester.enterText(field, 'الصورة توضح مكان التسريب');
    final submit = find.text('إرسال طلب استفسار');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
  });

  testWidgets('failed clarification keeps the composer state for retry', (
    tester,
  ) async {
    final booking = sampleBooking();
    final repo = _FakeBookingRepository(initialBooking: booking)
      ..throwClarificationFailure = true;
    final cubit = BookingCubit(repo)..openBookingDetails(booking);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const BookingDetailsScreen(bookingId: 'bk-101'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'نص الاستفسار',
    );
    await tester.enterText(field, 'أحتاج صورة إضافية');
    final submit = find.text('إرسال طلب استفسار');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(field).controller!.text,
      'أحتاج صورة إضافية',
    );
  });

  testWidgets('customer can cancel pending/clarification and cannot see provider actions', (
    tester,
  ) async {
    for (final status in [BookingStatus.pending, BookingStatus.clarification]) {
      final booking = sampleBooking(status: status);
      final repo = _FakeBookingRepository(initialBooking: booking);
      final cubit = BookingCubit(repo)..openBookingDetails(booking);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit,
            child: const BookingDetailsScreen(
              bookingId: 'bk-101',
              isCustomer: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('إلغاء الحجز قبل التنقل'), findsOneWidget);
      expect(find.text('رفض الطلب'), findsNothing);
      expect(find.text('قبول العرض'), findsNothing); // Customer's own offer
      expect(find.text('فتح المحادثة'), findsNothing);
    }
  });

  testWidgets('rejected and pre-accept cancelled bookings hide chat button and superseded offers hide accept', (
    tester,
  ) async {
    final rejected = sampleBooking(status: BookingStatus.rejected);
    final repo = _FakeBookingRepository(initialBooking: rejected);
    final cubit = BookingCubit(repo)..openBookingDetails(rejected);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const BookingDetailsScreen(bookingId: 'bk-101'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('فتح المحادثة'), findsNothing);

    final now = DateTime.now().add(const Duration(days: 2));
    final withSuperseded = sampleBooking().copyWith(
      offers: [
        PriceOffer(
          id: 'off-old',
          senderRole: 'CUSTOMER',
          amountPiastres: 40000,
          createdAt: now,
          status: 'SUPERSEDED',
        ),
      ],
    );
    final repo2 = _FakeBookingRepository(initialBooking: withSuperseded);
    final cubit2 = BookingCubit(repo2)..openBookingDetails(withSuperseded);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit2,
          child: const BookingDetailsScreen(bookingId: 'bk-101'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('قبول العرض'), findsNothing);
  });
}

