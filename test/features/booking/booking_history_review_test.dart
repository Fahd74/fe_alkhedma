import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:fe_alkhedma/features/authentication/application/auth_cubit.dart';
import 'package:fe_alkhedma/features/authentication/data/auth_repository.dart';
import 'package:fe_alkhedma/features/authentication/domain/auth_models.dart';
import 'package:fe_alkhedma/features/booking/application/booking_cubit.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_models.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_repository.dart';
import 'package:fe_alkhedma/features/booking/presentation/booking_details_screen.dart';
import 'package:fe_alkhedma/features/booking/presentation/booking_history_screen.dart';
import 'package:fe_alkhedma/features/reviews/presentation/review_screens.dart';

Booking _booking({
  String id = 'bk-1',
  BookingStatus status = BookingStatus.completed,
  bool hasReview = false,
}) {
  final now = DateTime.utc(2026, 12, 20, 10);
  return Booking(
    id: id,
    version: 5,
    status: status,
    serviceCategory: 'سباكة منزلية',
    customerName: 'منى حسن',
    providerName: 'أحمد علي',
    counterpartDisplayName: 'أحمد علي',
    problemSummary: 'تسريب مياه',
    startingPricePiastres: 30000,
    currentPricePiastres: 45000,
    isPriceAgreed: true,
    isAppointmentAgreed: true,
    requestedAppointment: now,
    confirmedAppointment: now,
    updatedAt: now,
    hasReview: hasReview,
  );
}

class _FakeBookingRepository implements BookingRepository {
  _FakeBookingRepository(this.bookings);

  List<Booking> bookings;
  int historyCalls = 0;
  int detailsCalls = 0;

  @override
  Future<BookingPage> getBookingHistory({
    BookingStatus? statusFilter,
    String? cursor,
  }) async {
    historyCalls++;
    return BookingPage(items: bookings, nextCursor: null, hasMore: false);
  }

  @override
  Future<Booking> getBookingDetails(String bookingId) async {
    detailsCalls++;
    return bookings.firstWhere((booking) => booking.id == bookingId);
  }

  @override
  Future<BookingPage> getActiveBookings({String? cursor}) async =>
      const BookingPage(items: [], nextCursor: null, hasMore: false);

  @override
  Future<BookingPage> getProviderBookingRequests({String? cursor}) async =>
      const BookingPage(items: [], nextCursor: null, hasMore: false);

  @override
  Future<BookingPage> getProviderScheduleForMonth({
    required int year,
    required int month,
    String? cursor,
  }) async => const BookingPage(items: [], nextCursor: null, hasMore: false);

  @override
  Future<Booking> acceptPriceOffer({
    required String bookingId,
    required String offerId,
    required int expectedVersion,
    required String idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<Booking> submitCounterOffer({
    required String bookingId,
    required int amountPiastres,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) => throw UnimplementedError();

  @override
  Future<Booking> proposeAppointment({
    required String bookingId,
    required DateTime proposedAt,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) => throw UnimplementedError();

  @override
  Future<Booking> respondToAppointmentProposal({
    required String bookingId,
    required String proposalId,
    required bool accept,
    required int expectedVersion,
    required String idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<Booking> requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaAssetIds = const [],
  }) => throw UnimplementedError();

  @override
  Future<Booking> respondToClarification({
    required String bookingId,
    required String clarificationId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaIds = const [],
  }) => throw UnimplementedError();

  @override
  Future<Booking> rejectBooking({
    required String bookingId,
    required BookingRejectionReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) => throw UnimplementedError();

  @override
  Future<Booking> cancelBooking({
    required String bookingId,
    required BookingCancellationReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) => throw UnimplementedError();

  @override
  Future<Booking> transitionExecutionStatus({
    required String bookingId,
    required BookingStatus targetStatus,
    required int expectedVersion,
    required String idempotencyKey,
  }) => throw UnimplementedError();
}

class _FakeAuthOperations implements AuthOperations {
  const _FakeAuthOperations(this.account);

  final AuthAccount account;

  @override
  Future<AuthAccount?> restoreSession() async => account;

  @override
  Future<AuthAccount?> signIn(String email, String password) async => account;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> startRegistration(RegistrationDraft draft) async {}

  @override
  Future<void> resendRegistrationOtp(String email) async {}

  @override
  Future<AuthAccount> verifyRegistration(
    RegistrationDraft draft,
    String code,
    String idempotencyKey,
  ) async => account;

  @override
  Future<void> requestPasswordResetOtp(String email) async {}

  @override
  Future<void> resendPasswordResetOtp(String email) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
    required String idempotencyKey,
  }) async {}
}

void main() {
  Future<
    ({
      _FakeBookingRepository repository,
      List<CustomerReviewRouteArgs> reviewArgs,
    })
  >
  pumpHistory(
    WidgetTester tester, {
    required List<Booking> bookings,
    String role = 'customer',
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakeBookingRepository(bookings);
    final bookingCubit = BookingCubit(repository);
    final authCubit = AuthCubit(
      _FakeAuthOperations(
        AuthAccount(
          accountId: role == 'customer' ? 'customer-1' : 'provider-1',
          fullName: 'مستخدم',
          email: 'user@example.test',
          role: role,
        ),
      ),
    );
    await authCubit.restoreSession();
    addTearDown(bookingCubit.close);
    addTearDown(authCubit.close);
    final reviewArgs = <CustomerReviewRouteArgs>[];
    final router = GoRouter(
      initialLocation: '/bookings/history',
      routes: [
        GoRoute(
          path: '/bookings/history',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider.value(value: bookingCubit),
              BlocProvider.value(value: authCubit),
            ],
            child: const BookingHistoryScreen(),
          ),
        ),
        GoRoute(
          path: '/bookings/:bookingId/review',
          name: 'customer-review',
          builder: (context, state) {
            reviewArgs.add(state.extra! as CustomerReviewRouteArgs);
            return Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('رجوع من التقييم'),
                ),
              ),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
    );
    await tester.pumpAndSettle();
    return (repository: repository, reviewArgs: reviewArgs);
  }

  testWidgets('history: customer taps review on unrated completed booking, '
      'returning reloads and hides the entry once rated', (tester) async {
    final env = await pumpHistory(tester, bookings: [_booking()]);

    expect(find.text('تقييم مقدم الخدمة'), findsOneWidget);
    expect(find.text('تم التقييم'), findsNothing);
    final callsBeforeTap = env.repository.historyCalls;

    await tester.tap(find.text('تقييم مقدم الخدمة'));
    await tester.pumpAndSettle();

    expect(find.text('رجوع من التقييم'), findsOneWidget);
    expect(env.reviewArgs, hasLength(1));
    expect(env.reviewArgs.single.bookingId, 'bk-1');
    expect(env.reviewArgs.single.bookingStatus, BookingStatus.completed);
    expect(env.reviewArgs.single.providerName, 'أحمد علي');

    // The review was published while the form was open.
    env.repository.bookings = [_booking(hasReview: true)];
    await tester.tap(find.text('رجوع من التقييم'));
    await tester.pumpAndSettle();

    expect(env.repository.historyCalls, greaterThan(callsBeforeTap));
    expect(find.text('تقييم مقدم الخدمة'), findsNothing);
    expect(find.text('تم التقييم'), findsOneWidget);
  });

  testWidgets('history: already-rated completed booking shows no entry', (
    tester,
  ) async {
    await pumpHistory(tester, bookings: [_booking(hasReview: true)]);

    expect(find.text('تقييم مقدم الخدمة'), findsNothing);
    expect(find.text('تم التقييم'), findsOneWidget);
  });

  testWidgets('history: provider never sees the customer review entry', (
    tester,
  ) async {
    await pumpHistory(tester, bookings: [_booking()], role: 'provider');

    expect(find.text('تقييم مقدم الخدمة'), findsNothing);
    expect(find.text('تم التقييم'), findsNothing);
  });

  testWidgets('history: cancelled and rejected bookings show no entry', (
    tester,
  ) async {
    await pumpHistory(
      tester,
      bookings: [
        _booking(id: 'bk-cancelled', status: BookingStatus.cancelled),
        _booking(id: 'bk-rejected', status: BookingStatus.rejected),
      ],
    );

    expect(find.text('تقييم مقدم الخدمة'), findsNothing);
    expect(find.text('تم التقييم'), findsNothing);
  });

  testWidgets(
    'details: customer taps review, returning refreshes to rated state',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _FakeBookingRepository([_booking()]);
      final bookingCubit = BookingCubit(repository)
        ..openBookingDetails(_booking());
      addTearDown(bookingCubit.close);
      final reviewArgs = <CustomerReviewRouteArgs>[];
      final router = GoRouter(
        initialLocation: '/details',
        routes: [
          GoRoute(
            path: '/details',
            builder: (context, state) => BlocProvider.value(
              value: bookingCubit,
              child: const BookingDetailsScreen(
                bookingId: 'bk-1',
                isCustomer: true,
              ),
            ),
          ),
          GoRoute(
            path: '/bookings/:bookingId/review',
            name: 'customer-review',
            builder: (context, state) {
              reviewArgs.add(state.extra! as CustomerReviewRouteArgs);
              return Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => context.pop(),
                    child: const Text('رجوع من التقييم'),
                  ),
                ),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          builder: (context, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تقييم مقدم الخدمة'), findsOneWidget);
      final detailsCallsBeforeTap = repository.detailsCalls;

      await tester.ensureVisible(find.text('تقييم مقدم الخدمة'));
      await tester.tap(find.text('تقييم مقدم الخدمة'));
      await tester.pumpAndSettle();
      expect(reviewArgs.single.bookingId, 'bk-1');
      expect(reviewArgs.single.bookingStatus, BookingStatus.completed);

      repository.bookings = [_booking(hasReview: true)];
      await tester.tap(find.text('رجوع من التقييم'));
      await tester.pumpAndSettle();

      expect(repository.detailsCalls, greaterThan(detailsCallsBeforeTap));
      expect(find.text('تقييم مقدم الخدمة'), findsNothing);
      expect(find.text('تم التقييم'), findsOneWidget);
    },
  );

  testWidgets('details: already-rated and provider views show no entry', (
    tester,
  ) async {
    Future<void> pumpDetails(Booking booking, {required bool isCustomer}) {
      final repository = _FakeBookingRepository([booking]);
      final bookingCubit = BookingCubit(repository)
        ..openBookingDetails(booking);
      addTearDown(bookingCubit.close);
      return tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: BlocProvider.value(
              value: bookingCubit,
              child: BookingDetailsScreen(
                bookingId: booking.id,
                isCustomer: isCustomer,
              ),
            ),
          ),
        ),
      );
    }

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpDetails(_booking(hasReview: true), isCustomer: true);
    await tester.pumpAndSettle();
    expect(find.text('تقييم مقدم الخدمة'), findsNothing);
    expect(find.text('تم التقييم'), findsOneWidget);

    await pumpDetails(_booking(), isCustomer: false);
    await tester.pumpAndSettle();
    expect(find.text('تقييم مقدم الخدمة'), findsNothing);
    expect(find.text('تم التقييم'), findsNothing);

    await pumpDetails(
      _booking(status: BookingStatus.inProgress),
      isCustomer: true,
    );
    await tester.pumpAndSettle();
    expect(find.text('تقييم مقدم الخدمة'), findsNothing);
    expect(find.text('تم التقييم'), findsNothing);
  });
}
