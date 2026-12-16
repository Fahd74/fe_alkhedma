// ignore_for_file: avoid_relative_lib_imports
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../lib/core/network/api_exceptions.dart';
import '../../../lib/features/bookings/application/booking_cubit.dart';
import '../../../lib/features/bookings/data/booking_repository.dart';
import '../../../lib/features/bookings/domain/booking_data.dart';
import '../../../lib/features/bookings/presentation/bookings_screen.dart';

class _FakeBookingRepository implements BookingRepository {
  _FakeBookingRepository({required this.items});

  List<BookingData> items;
  bool nextConflict = false;
  int? lastExpectedVersion;

  @override
  Future loadBookings() async => items;

  @override
  Future createBooking(BookingData booking) async => booking;

  @override
  Future submitPriceOffer({
    required String bookingId,
    required int expectedVersion,
    required int pricePiastres,
    String note = '',
  }) async {
    lastExpectedVersion = expectedVersion;
    if (nextConflict) {
      throw const ApiException(
        message: 'Conflict',
        statusCode: 409,
        code: 'VERSION_CONFLICT',
      );
    }
    final updated = items.first.copyWith(
      version: expectedVersion + 1,
      offeredPricePiastres: pricePiastres,
    );
    items = [updated, ...items.skip(1)];
    return updated;
  }

  @override
  Future proposeAppointment({
    required String bookingId,
    required int expectedVersion,
    required String scheduledAt,
    String note = '',
  }) async {
    lastExpectedVersion = expectedVersion;
    return items.first.copyWith(
      version: expectedVersion + 1,
      proposedScheduledAt: scheduledAt,
    );
  }

  @override
  Future requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String prompt,
  }) async {
    lastExpectedVersion = expectedVersion;
    final updated = items.first.copyWith(
      version: expectedVersion + 1,
      status: 'clarification',
      clarificationPrompt: prompt,
    );
    items = [updated, ...items.skip(1)];
    return updated;
  }

  @override
  Future replyClarification({
    required String bookingId,
    required int expectedVersion,
    required String reply,
  }) async {
    lastExpectedVersion = expectedVersion;
    final updated = items.first.copyWith(
      version: expectedVersion + 1,
      status: 'pending',
      clarificationReply: reply,
    );
    items = [updated, ...items.skip(1)];
    return updated;
  }

  @override
  Future rejectBooking({
    required String bookingId,
    required int expectedVersion,
    required String reason,
    String details = '',
  }) async {
    lastExpectedVersion = expectedVersion;
    final updated = items.first.copyWith(
      version: expectedVersion + 1,
      status: 'rejected',
      rejectionReason: reason,
    );
    items = [updated, ...items.skip(1)];
    return updated;
  }

  @override
  Future cancelBooking({
    required String bookingId,
    required int expectedVersion,
    required String reason,
    String details = '',
  }) async {
    lastExpectedVersion = expectedVersion;
    final updated = items.first.copyWith(
      version: expectedVersion + 1,
      status: 'cancelled',
      cancellationReason: reason,
    );
    items = [updated, ...items.skip(1)];
    return updated;
  }

  @override
  Future updateExecutionStatus({
    required String bookingId,
    required int expectedVersion,
    required String nextStatus,
  }) async {
    lastExpectedVersion = expectedVersion;
    final updated = items.first.copyWith(
      version: expectedVersion + 1,
      status: nextStatus,
    );
    items = [updated, ...items.skip(1)];
    return updated;
  }
}

void main() {
  testWidgets(
    'shows role-specific actions, validation error, and 409 conflict handling',
    (tester) async {
      final repo = _FakeBookingRepository(
        items: const [
          BookingData(
            id: 'b-1',
            serviceName: 'سباكة',
            scheduledAt: '2026-12-20T10:00:00Z',
            status: 'pending',
            version: 2,
          ),
        ],
      );
      final cubit = BookingsCubit(repository: repo)..load();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit,
            child: const BookingsScreen(initialRole: 'provider'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('رفض الطلب'), findsOneWidget);
      expect(find.text('إلغاء الحجز'), findsNothing);

      await tester.tap(find.text('إرسال عرض السعر'));
      await tester.pumpAndSettle();
      expect(find.text('يرجى إدخال مبلغ عرض سعر صحيح.'), findsOneWidget);

      repo.nextConflict = true;
      await tester.enterText(
        find.widgetWithText(TextField, 'عرض سعر جديد (بالقروش)'),
        '50000',
      );
      await tester.tap(find.text('إرسال عرض السعر'));
      await tester.pumpAndSettle();

      expect(repo.lastExpectedVersion, 2);
      expect(
        find.text(
          'تم تحديث الحجز من جهة أخرى (تعارض نسخة). تم تحديث البيانات، راجعيها ثم أعيدي المحاولة.',
        ),
        findsOneWidget,
      );
    },
  );
}
