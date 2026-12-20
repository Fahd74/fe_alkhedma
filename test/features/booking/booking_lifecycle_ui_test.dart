import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/features/booking/application/booking_cubit.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_models.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_repository.dart';
import 'package:fe_alkhedma/features/booking/presentation/customer_active_bookings_screen.dart';
import 'package:fe_alkhedma/features/booking/presentation/booking_details_screen.dart';
import 'package:fe_alkhedma/features/booking/presentation/provider_booking_inbox_screen.dart';

class _FakeBookingRepository implements BookingRepository {
  _FakeBookingRepository({required this.initialBooking});

  Booking initialBooking;
  bool throwVersionConflictOnNextMutation = false;
  bool conflictHasOccurred = false;
  Booking? bookingAfterConflict;
  Booking? bookingDetailsResult;
  List<Booking>? activeBookingResults;
  int bookingDetailsCalls = 0;
  final List<String> counterOfferKeys = [];
  bool throwCounterOfferOnce = false;
  bool throwClarificationFailure = false;

  @override
  Future<List<Booking>> getActiveBookings({String? cursor}) async =>
      activeBookingResults ?? [initialBooking];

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
  }) async =>
      initialBooking.status.isTerminal &&
          (statusFilter == null || initialBooking.status == statusFilter)
      ? [initialBooking]
      : const [];

  @override
  Future<Booking> getBookingDetails(String bookingId) async {
    bookingDetailsCalls += 1;
    return conflictHasOccurred
        ? bookingAfterConflict ?? initialBooking
        : bookingDetailsResult ?? initialBooking;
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
      status: initialBooking.isAppointmentAgreed
          ? BookingStatus.accepted
          : BookingStatus.pending,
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
    counterOfferKeys.add(idempotencyKey);
    if (throwCounterOfferOnce) {
      throwCounterOfferOnce = false;
      throw StateError('The request outcome is unknown.');
    }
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
    final proposal = AppointmentProposal(
      id: 'proposal-${initialBooking.version + 1}',
      proposedByRole: 'PROVIDER',
      proposedAt: proposedAt,
      status: 'PENDING',
      createdAt: DateTime.now(),
      note: note,
    );
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      requestedAppointment: proposedAt,
      appointmentProposals: [...initialBooking.appointmentProposals, proposal],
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
    final proposal = initialBooking.appointmentProposals.firstWhere(
      (item) => item.id == proposalId,
    );
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      status: accept && initialBooking.isPriceAgreed
          ? BookingStatus.accepted
          : initialBooking.status,
      isAppointmentAgreed: accept || initialBooking.isAppointmentAgreed,
      confirmedAppointment: accept
          ? proposal.proposedAt
          : initialBooking.confirmedAppointment,
      appointmentProposals: initialBooking.appointmentProposals
          .map(
            (item) => item.id == proposalId
                ? AppointmentProposal(
                    id: item.id,
                    proposedByRole: item.proposedByRole,
                    proposedAt: item.proposedAt,
                    status: accept ? 'ACCEPTED' : 'DECLINED',
                    createdAt: item.createdAt,
                    note: item.note,
                  )
                : item,
          )
          .toList(),
    );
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
    initialBooking = initialBooking.copyWith(
      version: expectedVersion + 1,
      status: BookingStatus.pending,
      hasProviderResponded: true,
    );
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
          status: 'PROPOSED',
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

  testWidgets('Customer active list hides terminal bookings', (tester) async {
    final active = sampleBooking(
      status: BookingStatus.accepted,
      isPriceAgreed: true,
      isAppointmentAgreed: true,
    ).copyWith(counterpartDisplayName: 'مقدم الخدمة');
    final completed = active.copyWith(
      id: 'bk-completed',
      status: BookingStatus.completed,
    );
    final repo = _FakeBookingRepository(initialBooking: active)
      ..activeBookingResults = [active, completed];
    final cubit = BookingCubit(repo);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const CustomerActiveBookingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('حجوزاتي النشطة'), findsOneWidget);
    expect(find.text('مقدم الخدمة'), findsOneWidget);
    expect(find.text('مكتمل'), findsNothing);
    expect(find.textContaining('السعر المتفق عليه'), findsOneWidget);
  });

  test(
    'execution transitions remove a completed booking from active state',
    () async {
      final booking = sampleBooking(
        status: BookingStatus.accepted,
        isPriceAgreed: true,
        isAppointmentAgreed: true,
      );
      final repo = _FakeBookingRepository(initialBooking: booking)
        ..activeBookingResults = [booking];
      final cubit = BookingCubit(repo);
      await cubit.loadActiveBookings();

      await cubit.transitionStatus(
        booking: cubit.state.activeBookings.single,
        targetStatus: BookingStatus.onTheWay,
      );
      await cubit.transitionStatus(
        booking: cubit.state.selectedBooking!,
        targetStatus: BookingStatus.inProgress,
      );
      await cubit.transitionStatus(
        booking: cubit.state.selectedBooking!,
        targetStatus: BookingStatus.completed,
      );

      expect(cubit.state.activeBookings, isEmpty);
      expect(cubit.state.selectedBooking?.status, BookingStatus.completed);
    },
  );

  test(
    'Customer and Provider complete clarification, agreement, and execution',
    () async {
      final repository = _FakeBookingRepository(
        initialBooking: sampleBooking(),
      );
      final customer = BookingCubit(repository);
      final provider = BookingCubit(repository);

      await provider.loadProviderRequests();
      expect(provider.state.requests.single.status, BookingStatus.pending);

      final clarificationCreated = await provider.requestClarification(
        booking: provider.state.requests.single,
        text: 'هل السعر يشمل قطع الغيار؟',
      );
      expect(clarificationCreated, isTrue);
      expect(repository.initialBooking.status, BookingStatus.clarification);

      await customer.loadActiveBookings();
      final clarificationAnswered = await customer.respondToClarification(
        booking: customer.state.activeBookings.single,
        clarificationId: 'clarification-1',
        text: 'نعم، السعر يشمل القطع.',
      );
      expect(clarificationAnswered, isTrue);
      expect(repository.initialBooking.status, BookingStatus.pending);

      await provider.loadProviderRequests();
      await provider.submitCounterOffer(
        booking: provider.state.requests.single,
        amountPiastres: 52000,
      );
      await customer.loadActiveBookings();
      await customer.acceptOffer(
        booking: customer.state.activeBookings.single,
        offerId: 'offer-provider-1',
      );
      expect(repository.initialBooking.isPriceAgreed, isTrue);
      expect(repository.initialBooking.status, BookingStatus.pending);

      await provider.loadProviderRequests();
      await provider.proposeAppointment(
        booking: provider.state.requests.single,
        proposedAt: DateTime.now().add(const Duration(days: 4)),
      );
      await customer.loadActiveBookings();
      final proposalId =
          repository.initialBooking.appointmentProposals.single.id;
      await customer.respondToAppointmentProposal(
        booking: customer.state.activeBookings.single,
        proposalId: proposalId,
        accept: true,
      );
      expect(repository.initialBooking.status, BookingStatus.accepted);

      await provider.loadProviderRequests();
      expect(provider.state.requests, isEmpty);
      await provider.loadScheduleMonth(DateTime.now());
      expect(
        provider.state.scheduleBookings.single.status,
        BookingStatus.accepted,
      );
      await provider.transitionStatus(
        booking: provider.state.scheduleBookings.single,
        targetStatus: BookingStatus.inProgress,
      );
      await provider.transitionStatus(
        booking: provider.state.selectedBooking!,
        targetStatus: BookingStatus.completed,
      );

      await customer.loadActiveBookings();
      await customer.loadHistory();
      await provider.loadHistory();
      expect(customer.state.activeBookings, isEmpty);
      expect(
        customer.state.historyBookings.single.status,
        BookingStatus.completed,
      );
      expect(
        provider.state.historyBookings.single.status,
        BookingStatus.completed,
      );

      await customer.close();
      await provider.close();
    },
  );

  testWidgets('Details refreshes the full aggregate when opened', (
    tester,
  ) async {
    final booking = sampleBooking();
    final expanded = booking.copyWith(
      offers: [
        ...booking.offers,
        PriceOffer(
          id: 'off-2',
          senderRole: 'PROVIDER',
          amountPiastres: 52000,
          createdAt: DateTime.now(),
          status: 'PENDING',
        ),
      ],
    );
    final repo = _FakeBookingRepository(initialBooking: booking)
      ..bookingDetailsResult = expanded;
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

    expect(repo.bookingDetailsCalls, 1);
    expect(find.textContaining('52000'), findsOneWidget);
  });

  test(
    'idempotency key is reused only for an identical explicit retry',
    () async {
      final booking = sampleBooking();
      final repo = _FakeBookingRepository(initialBooking: booking)
        ..throwCounterOfferOnce = true;
      final cubit = BookingCubit(repo);

      await cubit.submitCounterOffer(booking: booking, amountPiastres: 52000);
      await cubit.submitCounterOffer(booking: booking, amountPiastres: 52000);
      await cubit.submitCounterOffer(
        booking: repo.initialBooking,
        amountPiastres: 53000,
      );

      expect(repo.counterOfferKeys, hasLength(3));
      expect(repo.counterOfferKeys.first, isNotEmpty);
      expect(repo.counterOfferKeys[1], repo.counterOfferKeys.first);
      expect(repo.counterOfferKeys[2], isNot(repo.counterOfferKeys[1]));
    },
  );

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
}
