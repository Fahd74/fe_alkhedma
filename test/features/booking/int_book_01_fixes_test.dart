import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/booking/application/booking_cubit.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_repository.dart';
import 'package:fe_alkhedma/features/booking/data/booking_request_repository.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_models.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_repository.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_request.dart';
import 'package:fe_alkhedma/features/booking/presentation/booking_details_screen.dart';
import 'package:fe_alkhedma/features/booking/presentation/booking_history_screen.dart';
import 'package:fe_alkhedma/features/booking/presentation/booking_request_screen.dart';
import 'package:fe_alkhedma/features/booking/presentation/customer_active_bookings_screen.dart';
import 'package:fe_alkhedma/features/booking/presentation/provider_booking_inbox_screen.dart';
import 'package:fe_alkhedma/features/booking/presentation/provider_schedule_screen.dart';

class _FakeRepo implements BookingRepository {
  _FakeRepo(this.booking);

  Booking booking;
  final Map<String?, BookingPage> activePages = {};
  final List<String?> activeCursors = [];
  final Map<String?, BookingPage> schedulePages = {};
  final List<String?> scheduleCursors = [];
  final Map<String?, BookingPage> historyPages = {};
  final Map<String?, Future<BookingPage>> delayedHistoryPages = {};
  final List<String?> historyCursors = [];
  bool failHistory = false;
  Booking? detailsResult;
  bool failDetails = false;
  bool failCounterOnce = false;
  final List<String> counterKeys = [];
  final List<String> clarificationKeys = [];
  final List<String> transitionKeys = [];

  @override
  Future<BookingPage> getActiveBookings({String? cursor}) async {
    activeCursors.add(cursor);
    return activePages[cursor] ??
        BookingPage(items: [booking], nextCursor: null, hasMore: false);
  }

  @override
  Future<BookingPage> getProviderBookingRequests({String? cursor}) =>
      getActiveBookings(cursor: cursor);

  @override
  Future<BookingPage> getProviderScheduleForMonth({
    required int year,
    required int month,
    String? cursor,
  }) async {
    scheduleCursors.add(cursor);
    return schedulePages[cursor] ??
        BookingPage(items: [booking], nextCursor: null, hasMore: false);
  }

  @override
  Future<BookingPage> getBookingHistory({
    BookingStatus? statusFilter,
    String? cursor,
  }) async {
    historyCursors.add(cursor);
    if (failHistory) throw StateError('history unavailable');
    final delayedPage = delayedHistoryPages[cursor];
    if (delayedPage != null) return delayedPage;
    return historyPages[cursor] ??
        const BookingPage(items: [], nextCursor: null, hasMore: false);
  }

  @override
  Future<Booking> getBookingDetails(String bookingId) async {
    if (failDetails) throw StateError('network down');
    return detailsResult ?? booking;
  }

  @override
  Future<Booking> acceptPriceOffer({
    required String bookingId,
    required String offerId,
    required int expectedVersion,
    required String idempotencyKey,
  }) async => booking = booking.copyWith(
    version: expectedVersion + 1,
    isPriceAgreed: true,
  );

  @override
  Future<Booking> submitCounterOffer({
    required String bookingId,
    required int amountPiastres,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) async {
    counterKeys.add(idempotencyKey);
    if (failCounterOnce) {
      failCounterOnce = false;
      throw StateError('unknown result');
    }
    return booking = booking.copyWith(
      version: expectedVersion + 1,
      currentPricePiastres: amountPiastres,
    );
  }

  @override
  Future<Booking> proposeAppointment({
    required String bookingId,
    required DateTime proposedAt,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) async => booking = booking.copyWith(
    version: expectedVersion + 1,
    requestedAppointment: proposedAt,
    isAppointmentAgreed: true,
    confirmedAppointment: proposedAt,
  );

  @override
  Future<Booking> respondToAppointmentProposal({
    required String bookingId,
    required String proposalId,
    required bool accept,
    required int expectedVersion,
    required String idempotencyKey,
  }) async => booking = booking.copyWith(version: expectedVersion + 1);

  @override
  Future<Booking> requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaAssetIds = const [],
  }) async {
    clarificationKeys.add(idempotencyKey);
    return booking = booking.copyWith(
      version: expectedVersion + 1,
      status: BookingStatus.clarification,
    );
  }

  @override
  Future<Booking> respondToClarification({
    required String bookingId,
    required String clarificationId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaIds = const [],
  }) async => booking = booking.copyWith(
    version: expectedVersion + 1,
    status: BookingStatus.pending,
  );

  @override
  Future<Booking> rejectBooking({
    required String bookingId,
    required BookingRejectionReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) async => booking = booking.copyWith(
    version: expectedVersion + 1,
    status: BookingStatus.rejected,
  );

  @override
  Future<Booking> cancelBooking({
    required String bookingId,
    required BookingCancellationReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) async => booking = booking.copyWith(
    version: expectedVersion + 1,
    status: BookingStatus.cancelled,
  );

  @override
  Future<Booking> transitionExecutionStatus({
    required String bookingId,
    required BookingStatus targetStatus,
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    transitionKeys.add(idempotencyKey);
    return booking = booking.copyWith(
      version: expectedVersion + 1,
      status: targetStatus,
    );
  }
}

Booking _booking({
  String id = 'bk-1',
  BookingStatus status = BookingStatus.pending,
  int version = 1,
  DateTime? updatedAt,
}) {
  final when = updatedAt ?? DateTime(2026, 12, 21, 10);
  return Booking(
    id: id,
    version: version,
    status: status,
    serviceCategory: 'سباكة',
    customerName: 'أحمد محمود',
    providerName: 'محمد السباك',
    counterpartDisplayName: 'أحمد محمود',
    problemSummary: 'تسريب مياه',
    startingPricePiastres: 30000,
    currentPricePiastres: 52000,
    isPriceAgreed: false,
    isAppointmentAgreed: false,
    requestedAppointment: DateTime(2026, 12, 25, 10),
    updatedAt: when,
    offers: [
      PriceOffer(
        id: 'off-1',
        senderRole: 'provider',
        amountPiastres: 52000,
        createdAt: when,
        status: 'PENDING',
      ),
    ],
  );
}

void main() {
  test('detail refresh preserves the selected history status filter', () async {
    final rejected = _booking(id: 'rejected', status: BookingStatus.rejected);
    final completed = _booking(
      id: 'completed',
      status: BookingStatus.completed,
    );
    final repo = _FakeRepo(completed)..detailsResult = completed;
    repo.historyPages[null] = BookingPage(
      items: [rejected],
      nextCursor: null,
      hasMore: false,
    );
    final cubit = BookingCubit(repo);
    await cubit.loadHistory(statusFilter: BookingStatus.rejected);
    await cubit.openBookingDetails(completed);
    await cubit.refreshBookingDetails(completed.id);
    expect(cubit.state.historyStatusFilter, BookingStatus.rejected);
    expect(cubit.state.historyBookings.map((b) => b.id), ['rejected']);

    repo.detailsResult = _booking(
      id: 'another-rejected',
      status: BookingStatus.rejected,
    );
    await cubit.refreshBookingDetails('another-rejected');
    expect(
      cubit.state.historyBookings.map((b) => b.id),
      containsAll(['rejected', 'another-rejected']),
    );
    await cubit.close();
  });

  testWidgets('booking history exposes and loads the next API page', (
    tester,
  ) async {
    final repo = _FakeRepo(_booking());
    repo.historyPages[null] = BookingPage(
      items: [_booking(id: 'history-first', status: BookingStatus.completed)],
      nextCursor: 'history-page-2',
      hasMore: true,
    );
    repo.historyPages['history-page-2'] = BookingPage(
      items: [
        _booking(
          id: 'history-second',
          status: BookingStatus.rejected,
        ).copyWith(currentPricePiastres: 59000),
      ],
      nextCursor: null,
      hasMore: false,
    );
    final cubit = BookingCubit(repo);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const BookingHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تحميل المزيد'), findsOneWidget);
    await tester.tap(find.text('تحميل المزيد'));
    await tester.pumpAndSettle();

    expect(find.textContaining('590 ج.م'), findsOneWidget);
    expect(find.text('تحميل المزيد'), findsNothing);
    expect(repo.historyCursors, [null, 'history-page-2']);
    await cubit.close();
  });

  testWidgets('booking history can continue after an empty page', (
    tester,
  ) async {
    final repo = _FakeRepo(_booking());
    repo.historyPages[null] = const BookingPage(
      items: [],
      nextCursor: 'history-page-2',
      hasMore: true,
    );
    repo.historyPages['history-page-2'] = BookingPage(
      items: [
        _booking(id: 'history-after-empty', status: BookingStatus.completed),
      ],
      nextCursor: null,
      hasMore: false,
    );
    final cubit = BookingCubit(repo);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const BookingHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('لا توجد حجوزات في الصفحة الحالية'), findsOneWidget);
    expect(find.text('تحميل المزيد'), findsOneWidget);
    await tester.tap(find.text('تحميل المزيد'));
    await tester.pumpAndSettle();

    expect(find.text('لا توجد حجوزات في الصفحة الحالية'), findsNothing);
    expect(find.textContaining('520 ج.م'), findsOneWidget);
    expect(repo.historyCursors, [null, 'history-page-2']);
    await cubit.close();
  });

  testWidgets(
    'provider schedule loads more when the selected day is not loaded',
    (tester) async {
      final repo = _FakeRepo(_booking());
      final selectedDay = DateTime.now();
      repo.schedulePages[null] = const BookingPage(
        items: [],
        nextCursor: 'schedule-page-2',
        hasMore: true,
      );
      repo.schedulePages['schedule-page-2'] = BookingPage(
        items: [
          _booking(status: BookingStatus.accepted).copyWith(
            requestedAppointment: selectedDay,
            confirmedAppointment: selectedDay,
          ),
        ],
        nextCursor: null,
        hasMore: false,
      );
      final cubit = BookingCubit(repo);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit,
            child: const ProviderScheduleScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تحميل المزيد'), findsOneWidget);
      await tester.tap(find.text('تحميل المزيد'));
      await tester.pumpAndSettle();

      expect(find.text('تحميل المزيد'), findsNothing);
      expect(find.text('أحمد محمود'), findsOneWidget);
      expect(repo.scheduleCursors, [null, 'schedule-page-2']);
      await cubit.close();
    },
  );

  testWidgets('provider schedule selects a day in the navigated month', (
    tester,
  ) async {
    final cubit = BookingCubit(_FakeRepo(_booking()));
    final now = DateTime.now();
    final expectedMonth = DateTime(now.year, now.month - 1);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const ProviderScheduleScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('الشهر السابق'));
    await tester.pumpAndSettle();

    expect(cubit.state.selectedScheduleDate.year, expectedMonth.year);
    expect(cubit.state.selectedScheduleDate.month, expectedMonth.month);
    expect(cubit.state.selectedScheduleDate.day, 1);
    await cubit.close();
  });

  test(
    'history pages merge by service appointment with newest appointment first',
    () async {
      final repo = _FakeRepo(_booking());
      final olderAppointment =
          _booking(
            id: 'older-appointment',
            status: BookingStatus.completed,
            updatedAt: DateTime(2026, 12, 20),
          ).copyWith(
            requestedAppointment: DateTime(2026, 12, 5),
            confirmedAppointment: DateTime(2026, 12, 5),
          );
      final newerAppointment =
          _booking(
            id: 'newer-appointment',
            status: BookingStatus.completed,
            updatedAt: DateTime(2026, 12, 15),
          ).copyWith(
            requestedAppointment: DateTime(2026, 12, 25),
            confirmedAppointment: DateTime(2026, 12, 25),
          );
      final oldestAppointment = _booking(
        id: 'oldest-appointment',
        status: BookingStatus.rejected,
        updatedAt: DateTime(2026, 12, 21),
      ).copyWith(requestedAppointment: DateTime(2026, 12, 1));
      repo.historyPages[null] = BookingPage(
        items: [olderAppointment, newerAppointment],
        nextCursor: 'history-page-2',
        hasMore: true,
      );
      repo.historyPages['history-page-2'] = BookingPage(
        items: [oldestAppointment],
        nextCursor: null,
        hasMore: false,
      );
      final cubit = BookingCubit(repo);

      await cubit.loadHistory();
      expect(cubit.state.historyBookings.map((item) => item.id), [
        'newer-appointment',
        'older-appointment',
      ]);
      expect(cubit.state.historyHasMore, isTrue);

      await cubit.loadMoreHistory();
      expect(cubit.state.historyBookings.map((item) => item.id), [
        'newer-appointment',
        'older-appointment',
        'oldest-appointment',
      ]);
      expect(cubit.state.historyHasMore, isFalse);
      expect(repo.historyCursors, [null, 'history-page-2']);
      await cubit.close();
    },
  );

  test(
    'failed history filter change does not show the previous filter',
    () async {
      final repo = _FakeRepo(_booking());
      repo.historyPages[null] = BookingPage(
        items: [_booking(id: 'completed', status: BookingStatus.completed)],
        nextCursor: null,
        hasMore: false,
      );
      final cubit = BookingCubit(repo);

      await cubit.loadHistory();
      expect(cubit.state.historyBookings, hasLength(1));

      repo.failHistory = true;
      await cubit.loadHistory(statusFilter: BookingStatus.rejected);

      expect(cubit.state.historyBookings, isEmpty);
      expect(cubit.state.historyStatusFilter, BookingStatus.rejected);
      expect(cubit.state.errorMessage, isNotNull);
      await cubit.close();
    },
  );

  test(
    'provider schedule exposes pages and orders loaded appointments',
    () async {
      final repo = _FakeRepo(_booking());
      repo.schedulePages[null] = BookingPage(
        items: [
          _booking(
            id: 'later',
            status: BookingStatus.accepted,
            updatedAt: DateTime(2026, 12, 20),
          ).copyWith(confirmedAppointment: DateTime(2026, 12, 25)),
        ],
        nextCursor: 'schedule-page-2',
        hasMore: true,
      );
      repo.schedulePages['schedule-page-2'] = BookingPage(
        items: [
          _booking(
            id: 'earlier',
            status: BookingStatus.inProgress,
            updatedAt: DateTime(2026, 12, 21),
          ).copyWith(confirmedAppointment: DateTime(2026, 12, 5)),
        ],
        nextCursor: null,
        hasMore: false,
      );
      final cubit = BookingCubit(repo);

      await cubit.loadScheduleMonth(DateTime(2026, 12));

      expect(cubit.state.scheduleBookings.map((item) => item.id), ['later']);
      expect(cubit.state.scheduleHasMore, isTrue);
      expect(repo.scheduleCursors, [null]);

      await cubit.loadMoreSchedule();

      expect(cubit.state.scheduleBookings.map((item) => item.id), [
        'earlier',
        'later',
      ]);
      expect(cubit.state.scheduleHasMore, isFalse);
      expect(repo.scheduleCursors, [null, 'schedule-page-2']);
      await cubit.close();
    },
  );

  test('provider schedule stops when the API repeats its cursor', () async {
    final repo = _FakeRepo(_booking());
    repo.schedulePages[null] = BookingPage(
      items: [_booking(id: 'scheduled-first', status: BookingStatus.accepted)],
      nextCursor: 'schedule-page-2',
      hasMore: true,
    );
    repo.schedulePages['schedule-page-2'] = BookingPage(
      items: [_booking(id: 'scheduled-second', status: BookingStatus.accepted)],
      nextCursor: 'schedule-page-2',
      hasMore: true,
    );
    final cubit = BookingCubit(repo);

    await cubit.loadScheduleMonth(DateTime(2026, 12));
    await cubit.loadMoreSchedule();

    expect(cubit.state.scheduleBookings.map((item) => item.id), [
      'scheduled-first',
      'scheduled-second',
    ]);
    expect(cubit.state.scheduleNextCursor, isNull);
    expect(cubit.state.scheduleHasMore, isFalse);
    expect(cubit.state.errorMessage, contains('تعذر تحميل بقية جدول المواعيد'));
    await cubit.close();
  });

  test(
    'history refresh discards a page response from the previous request',
    () async {
      final repo = _FakeRepo(_booking());
      repo.historyPages[null] = BookingPage(
        items: [
          _booking(id: 'before-refresh', status: BookingStatus.completed),
        ],
        nextCursor: 'history-page-2',
        hasMore: true,
      );
      final stalePage = Completer<BookingPage>();
      repo.delayedHistoryPages['history-page-2'] = stalePage.future;
      final cubit = BookingCubit(repo);

      await cubit.loadHistory();
      final loadingMore = cubit.loadMoreHistory();

      repo.historyPages[null] = BookingPage(
        items: [_booking(id: 'after-refresh', status: BookingStatus.completed)],
        nextCursor: null,
        hasMore: false,
      );
      await cubit.loadHistory();
      stalePage.complete(
        BookingPage(
          items: [_booking(id: 'stale-page', status: BookingStatus.completed)],
          nextCursor: null,
          hasMore: false,
        ),
      );
      await loadingMore;

      expect(cubit.state.historyBookings.map((item) => item.id), [
        'after-refresh',
      ]);
      expect(cubit.state.isLoadingMoreHistory, isFalse);
      expect(cubit.state.historyHasMore, isFalse);
      await cubit.close();
    },
  );

  test('history disables pagination when the API repeats its cursor', () async {
    final repo = _FakeRepo(_booking());
    repo.historyPages[null] = BookingPage(
      items: [_booking(id: 'history-first', status: BookingStatus.completed)],
      nextCursor: 'history-page-2',
      hasMore: true,
    );
    repo.historyPages['history-page-2'] = BookingPage(
      items: [_booking(id: 'history-second', status: BookingStatus.completed)],
      nextCursor: 'history-page-2',
      hasMore: true,
    );
    final cubit = BookingCubit(repo);

    await cubit.loadHistory();
    await cubit.loadMoreHistory();

    expect(cubit.state.historyBookings.map((item) => item.id), [
      'history-first',
      'history-second',
    ]);
    expect(cubit.state.historyNextCursor, isNull);
    expect(cubit.state.historyHasMore, isFalse);
    expect(cubit.state.errorMessage, contains('تعذر تحميل بقية سجل الحجوزات'));
    await cubit.close();
  });

  test('history stops when a later page returns an older cursor', () async {
    final repo = _FakeRepo(_booking());
    repo.historyPages[null] = BookingPage(
      items: [_booking(id: 'history-first', status: BookingStatus.completed)],
      nextCursor: 'history-page-2',
      hasMore: true,
    );
    repo.historyPages['history-page-2'] = BookingPage(
      items: [_booking(id: 'history-second', status: BookingStatus.completed)],
      nextCursor: 'history-page-3',
      hasMore: true,
    );
    repo.historyPages['history-page-3'] = BookingPage(
      items: [_booking(id: 'history-third', status: BookingStatus.completed)],
      nextCursor: 'history-page-2',
      hasMore: true,
    );
    final cubit = BookingCubit(repo);

    await cubit.loadHistory();
    await cubit.loadMoreHistory();
    await cubit.loadMoreHistory();

    expect(repo.historyCursors, [null, 'history-page-2', 'history-page-3']);
    expect(cubit.state.historyNextCursor, isNull);
    expect(cubit.state.historyHasMore, isFalse);
    expect(cubit.state.errorMessage, contains('تعذر تحميل بقية سجل الحجوزات'));
    await cubit.close();
  });

  test(
    'active list paginates beyond the first page without duplicates',
    () async {
      final repo = _FakeRepo(_booking());
      repo.activePages[null] = BookingPage(
        items: [
          _booking(id: 'bk-1'),
          _booking(id: 'bk-2'),
        ],
        nextCursor: 'cursor-2',
        hasMore: true,
      );
      repo.activePages['cursor-2'] = BookingPage(
        items: [
          _booking(id: 'bk-2'),
          _booking(id: 'bk-3'),
        ],
        nextCursor: null,
        hasMore: false,
      );
      final cubit = BookingCubit(repo);

      await cubit.loadActiveBookings();
      expect(cubit.state.activeBookings.map((b) => b.id), ['bk-1', 'bk-2']);
      expect(cubit.state.activeHasMore, isTrue);

      await cubit.loadMoreActiveBookings();
      expect(cubit.state.activeBookings.map((b) => b.id), [
        'bk-1',
        'bk-2',
        'bk-3',
      ]);
      expect(cubit.state.activeHasMore, isFalse);
      expect(repo.activeCursors, [null, 'cursor-2']);

      await cubit.loadMoreActiveBookings();
      expect(repo.activeCursors, hasLength(2));
    },
  );

  testWidgets('active card shows latest proposed price and real category', (
    tester,
  ) async {
    final repo = _FakeRepo(_booking());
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
    expect(find.text('سباكة'), findsOneWidget);
    expect(find.textContaining('520'), findsOneWidget);
    expect(find.textContaining('300'), findsNothing);
  });

  test(
    'detail refresh to a terminal status removes it from active list',
    () async {
      final booking = _booking(status: BookingStatus.accepted);
      final repo = _FakeRepo(booking)
        ..detailsResult = booking.copyWith(
          status: BookingStatus.completed,
          version: 5,
        );
      final cubit = BookingCubit(repo);
      await cubit.loadActiveBookings();
      await cubit.openBookingDetails(booking);
      await cubit.refreshBookingDetails(booking.id);

      expect(cubit.state.selectedBooking?.status, BookingStatus.completed);
      expect(cubit.state.activeBookings, isEmpty);
      expect(
        cubit.state.historyBookings.map((b) => b.id),
        contains(booking.id),
      );
    },
  );

  test(
    'detail refresh failure surfaces an error and keeps the snapshot',
    () async {
      final booking = _booking();
      final repo = _FakeRepo(booking)..failDetails = true;
      final cubit = BookingCubit(repo);
      await cubit.openBookingDetails(booking);
      await cubit.refreshBookingDetails(booking.id);

      expect(cubit.state.selectedBooking?.id, booking.id);
      expect(cubit.state.errorMessage, isNotNull);
      expect(cubit.state.errorMessage, contains('تعذر تحديث'));
    },
  );

  test('idempotency key survives an unknown-result failure across another '
      'operation', () async {
    final booking = _booking();
    final repo = _FakeRepo(booking)..failCounterOnce = true;
    final cubit = BookingCubit(repo);

    await cubit.submitCounterOffer(booking: booking, amountPiastres: 52000);
    // A different operation in between must not drop the pending key.
    await cubit.requestClarification(booking: booking, text: 'صورة أوضح؟');
    await cubit.submitCounterOffer(booking: booking, amountPiastres: 52000);

    expect(repo.counterKeys, hasLength(2));
    expect(repo.counterKeys.last, repo.counterKeys.first);
    expect(repo.clarificationKeys.single, isNot(repo.counterKeys.first));
  });

  group('provider path', () {
    testWidgets('inbox opens details for a pending request', (tester) async {
      final repo = _FakeRepo(_booking());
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

      await tester.tap(find.text('أحمد محمود'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(repo.activeCursors, isNotEmpty);
    });

    test('provider negotiation, clarification and execution flow', () async {
      final booking = _booking();
      final repo = _FakeRepo(booking);
      final cubit = BookingCubit(repo);
      await cubit.loadProviderRequests();
      expect(cubit.state.requests.single.id, booking.id);

      await cubit.submitCounterOffer(booking: booking, amountPiastres: 60000);
      expect(cubit.state.selectedBooking?.currentPricePiastres, 60000);
      expect(cubit.state.requests.single.currentPricePiastres, 60000);

      await cubit.requestClarification(
        booking: cubit.state.selectedBooking!,
        text: 'أحتاج صورة للمكان',
      );
      expect(cubit.state.selectedBooking?.status, BookingStatus.clarification);
      expect(cubit.state.requests.single.status, BookingStatus.clarification);

      // Customer answers, then both agreements land and execution runs.
      await cubit.respondToClarification(
        booking: cubit.state.selectedBooking!,
        clarificationId: 'cl-1',
        text: 'تم إرفاق الصورة',
      );
      final accepted = cubit.state.selectedBooking!.copyWith(
        status: BookingStatus.accepted,
        isPriceAgreed: true,
        isAppointmentAgreed: true,
      );
      repo.booking = accepted;
      await cubit.openBookingDetails(accepted);
      await cubit.transitionStatus(
        booking: accepted,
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
      expect(cubit.state.selectedBooking?.status, BookingStatus.completed);
      expect(cubit.state.activeBookings, isEmpty);
      expect(repo.transitionKeys.toSet(), hasLength(3));
    });

    test('provider rejection removes the request from the inbox', () async {
      final booking = _booking();
      final repo = _FakeRepo(booking);
      final cubit = BookingCubit(repo);
      await cubit.loadProviderRequests();
      await cubit.rejectBooking(
        booking: booking,
        reason: BookingRejectionReason.outsideCoverage,
      );
      expect(cubit.state.selectedBooking?.status, BookingStatus.rejected);
      expect(cubit.state.requests, isEmpty);
    });
  });

  testWidgets(
    'booking creation lands on the bookings tab with home still reachable',
    (tester) async {
      final appointment = DateTime.now().add(const Duration(days: 2));
      final draft = BookingRequestDraft(
        providerId: 'provider-1',
        providerServiceId: 'provider-1',
        problemDescription: 'تسريب مياه أسفل الحوض',
        initialOfferEgp: '350',
        requestedAppointmentAt: DateTime(
          appointment.year,
          appointment.month,
          appointment.day,
          appointment.hour,
          appointment.minute,
        ),
      );
      final router = GoRouter(
        initialLocation: '/bookings/new',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Text('shell-tab:${state.uri.queryParameters['tab']}'),
            ),
          ),
          GoRoute(
            path: '/bookings/new',
            builder: (context, state) => BookingRequestScreen(
              providerId: 'provider-1',
              providerServiceId: 'provider-1',
              providerName: 'مقدم الخدمة',
              serviceName: 'سباكة',
              ownerUid: 'customer-1',
              repository: BookingRequestRepository(_FakeRemote()),
              draftPersistence: _FakeDraftPersistence(
                StoredBookingDraft(draftId: 'd1', draft: draft),
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      final submit = find.text('إرسال طلب الحجز');
      await tester.scrollUntilVisible(
        submit,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('shell-tab:bookings'), findsOneWidget);
    },
  );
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
  _FakeDraftPersistence(this.stored);

  final StoredBookingDraft stored;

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
  }) async => stored;

  @override
  Future<void> delete({
    required String ownerUid,
    required String draftId,
  }) async {}
}
