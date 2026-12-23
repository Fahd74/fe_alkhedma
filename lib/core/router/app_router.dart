import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/booking/application/booking_cubit.dart';
import '../../features/booking/domain/booking_models.dart';
import '../../features/booking/domain/booking_repository.dart';
import '../../features/reviews/domain/review_repository.dart';
import '../../features/booking/presentation/booking_history_screen.dart';
import '../../features/booking/presentation/booking_request_screen.dart';
import '../../features/booking/presentation/customer_active_bookings_screen.dart';
import '../../features/booking/presentation/provider_booking_inbox_screen.dart';
import '../../features/booking/presentation/provider_schedule_screen.dart';
import '../di/injection_container.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/authentication/application/auth_cubit.dart';
import '../../features/authentication/presentation/auth_gate_screen.dart';
import '../../features/authentication/presentation/otp_screens.dart';
import '../../features/authentication/presentation/registration_screen.dart';
import '../../features/authentication/presentation/sign_in_screen.dart';
import '../../features/notifications/domain/booking_details_route.dart';
import '../../features/notifications/presentation/booking_details_route_screen.dart';
import '../../features/notifications/presentation/fcm_poc_screen.dart';
import '../../features/provider_setup/presentation/provider_setup_screen.dart';
import '../../features/reviews/data/review_draft_persistence.dart';
import '../../features/reviews/presentation/review_screens.dart';
import '../../features/discovery/presentation/customer_shell_screen.dart';

import '../storage/cache_refresh_lifecycle.dart';
import '../storage/encrypted_storage_service.dart';
import '../widgets/app_state_view.dart';
import '../widgets/app_tab_bar.dart';

class AppRoutes {
  static const String home = '/';
  static const String signIn = '/auth/sign-in';
  static const String register = '/auth/register';
  static const String verifyEmail = '/auth/verify-email';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String fcmPoc = '/fcm-poc';
  static const String providerSetup = '/provider-setup';
  static const String bookingRequest = '/bookings/new';
  static const String customerReview = '/bookings/:bookingId/review';
  static const String providerReply = '/reviews/:reviewId/reply';
  static const String customerReviewName = 'customer-review';
  static const String providerReplyName = 'provider-reply';
  static const String bookingHistory = '/bookings/history';
  static const String customerActiveBookings = '/bookings/active';
  static const String providerBookingInbox = '/provider/bookings';
  static const String providerSchedule = '/provider/schedule';
  static const String bookingDetails = BookingDetailsRoute.pattern;
  static const String bookingChat = '/bookings/:bookingId/chat';
  static const String bookingChatName = 'booking-chat';
  static const String providerDetails = '/providers/:providerId';
  static const String providerDetailsName = 'provider-details';
}

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: appNavigatorKey,
  initialLocation: AppRoutes.home,
  observers: [CacheRefreshRouteObserver()],
  errorBuilder: (context, state) => const Scaffold(
    body: AppErrorState(message: 'الصفحة المطلوبة غير متاحة.'),
  ),
  routes: [
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => AuthGateScreen(
        initialTab: state.uri.queryParameters['tab'] == 'bookings'
            ? AppTab.bookings
            : AppTab.home,
      ),
    ),
    GoRoute(
      path: AppRoutes.signIn,
      name: 'sign-in',
      builder: (context, state) => const SignInScreen(),
    ),
    GoRoute(
      path: AppRoutes.register,
      name: 'register',
      builder: (context, state) => const RegistrationScreen(),
    ),
    GoRoute(
      path: AppRoutes.verifyEmail,
      name: 'verify-email',
      builder: (context, state) => const RegistrationVerificationScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      name: 'forgot-password',
      builder: (context, state) => const PasswordResetRequestScreen(),
    ),
    GoRoute(
      path: AppRoutes.resetPassword,
      name: 'reset-password',
      builder: (context, state) => const PasswordResetScreen(),
    ),
    if (kDebugMode)
      GoRoute(
        path: AppRoutes.fcmPoc,
        name: 'fcm-poc',
        builder: (context, state) =>
            const AuthenticatedAppRoute(child: FcmPocScreen()),
      ),
    GoRoute(
      path: AppRoutes.providerSetup,
      name: 'provider-setup',
      builder: (context, state) => const AuthenticatedAppRoute(
        providerOnly: true,
        child: ProviderSetupRoute(),
      ),
    ),
    GoRoute(
      path: AppRoutes.bookingRequest,
      name: 'booking-request',
      builder: (context, state) {
        final args = state.extra;
        if (args is! BookingRequestRouteArgs) {
          return const AuthenticatedAppRoute(
            child: Scaffold(
              body: AppErrorState(message: 'الصفحة المطلوبة غير متاحة.'),
            ),
          );
        }
        return AuthenticatedAppRoute(
          child: BookingRequestScreen(
            providerId: args.providerId,
            providerServiceId: args.providerServiceId,
            providerName: args.providerName,
            serviceName: args.serviceName,
            ownerUid: args.ownerUid,
            repository: args.repository,
            draftPersistence: args.draftPersistence,
            defaultAddress: args.defaultAddress,
            pickImage: args.pickImage,
            mediaImageService: args.mediaImageService,
            mediaRepository: args.mediaRepository,
            mediaCompressionPolicy: args.mediaCompressionPolicy,
            imageSource: args.imageSource,
            onSubmitted: args.onSubmitted,
          ),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.customerReview,
      name: AppRoutes.customerReviewName,
      builder: (context, state) {
        final bookingId = state.pathParameters['bookingId'];
        final args = state.extra;
        if (bookingId == null ||
            args is! CustomerReviewRouteArgs ||
            args.bookingId != bookingId) {
          return const Scaffold(
            body: AppErrorState(message: 'بيانات المراجعة غير متاحة.'),
          );
        }
        return AuthenticatedAppRoute(
          customerOnly: true,
          child: Builder(
            builder: (context) {
              final auth = context.watch<AuthCubit>();
              final ownerUid = auth.state.ownerUid;
              if (ownerUid == null ||
                  ownerUid.isEmpty ||
                  (args.ownerUid != null && args.ownerUid != ownerUid)) {
                return const Scaffold(
                  body: AppErrorState(
                    message: 'تعذر تحديد الحساب الحالي للمسودة.',
                  ),
                );
              }
              bool sessionCurrent() =>
                  !auth.isClosed &&
                  auth.state.account != null &&
                  auth.state.ownerUid == ownerUid;
              Widget buildScreen(ReviewDraftPersistence persistence) =>
                  CustomerReviewScreen(
                    key: ValueKey((ownerUid, args.bookingId)),
                    repository: sl(),
                    bookingId: args.bookingId,
                    bookingStatus: args.bookingStatus,
                    providerName: args.providerName,
                    existingReview: args.existingReview,
                    draftPersistence: persistence,
                    ownerUid: ownerUid,
                    isSessionCurrent: sessionCurrent,
                    checkPublication: () async {
                      final booking = await sl<BookingRepository>()
                          .getBookingDetails(args.bookingId);
                      if (booking.id != args.bookingId) return null;
                      if (booking.hasReview) return true;
                      return booking.status == BookingStatus.completed
                          ? false
                          : null;
                    },
                  );
              if (args.draftPersistence != null)
                return buildScreen(args.draftPersistence!);
              if (!sl.isRegistered<Future<EncryptedStorageService>>()) {
                return const Scaffold(
                  body: AppErrorState(
                    message: 'التخزين المحمي للمسودات غير متاح.',
                  ),
                );
              }
              return ReviewDraftGate<EncryptedStorageService>(
                future: sl<Future<EncryptedStorageService>>(),
                builder: (storage) =>
                    buildScreen(EncryptedReviewDraftPersistence(storage)),
              );
            },
          ),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.providerReply,
      name: AppRoutes.providerReplyName,
      builder: (context, state) {
        final reviewId = state.pathParameters['reviewId'];
        final args = state.extra;
        if (reviewId == null ||
            args is! ProviderReplyRouteArgs ||
            args.reviewId != reviewId) {
          return const Scaffold(
            body: AppErrorState(message: 'بيانات الرد غير متاحة.'),
          );
        }
        return AuthenticatedAppRoute(
          providerOnly: true,
          child: Builder(
            builder: (context) {
              final auth = context.watch<AuthCubit>();
              final ownerUid = auth.state.ownerUid;
              if (ownerUid == null ||
                  ownerUid.isEmpty ||
                  (args.ownerUid != null && args.ownerUid != ownerUid)) {
                return const Scaffold(
                  body: AppErrorState(
                    message: 'تعذر تحديد الحساب الحالي للمسودة.',
                  ),
                );
              }
              bool sessionCurrent() =>
                  !auth.isClosed &&
                  auth.state.account != null &&
                  auth.state.ownerUid == ownerUid;
              Widget buildScreen(ReviewDraftPersistence persistence) =>
                  ProviderReplyScreen(
                    key: ValueKey((ownerUid, args.reviewId)),
                    repository: sl(),
                    reviewId: args.reviewId,
                    customerName: args.customerName,
                    existingReview: args.existingReview,
                    draftPersistence: persistence,
                    ownerUid: ownerUid,
                    isSessionCurrent: sessionCurrent,
                    checkPublication: () async {
                      final providerId = args.existingReview?.providerId;
                      if (providerId == null || providerId.isEmpty) return null;
                      String? cursor;
                      final visited = <String>{};
                      do {
                        if (!sessionCurrent()) return null;
                        final page = await sl<ReviewRepository>()
                            .listProviderReviews(
                              providerId: providerId,
                              cursor: cursor,
                            );
                        for (final review in page.items) {
                          if (review.reviewId == args.reviewId &&
                              review.providerId == providerId)
                            return review.hasReply;
                        }
                        if (!page.hasMore) return null;
                        cursor = page.nextCursor;
                        if (cursor == null ||
                            cursor.isEmpty ||
                            !visited.add(cursor))
                          return null;
                      } while (true);
                    },
                  );
              if (args.draftPersistence != null)
                return buildScreen(args.draftPersistence!);
              if (!sl.isRegistered<Future<EncryptedStorageService>>()) {
                return const Scaffold(
                  body: AppErrorState(
                    message: 'التخزين المحمي للمسودات غير متاح.',
                  ),
                );
              }
              return ReviewDraftGate<EncryptedStorageService>(
                future: sl<Future<EncryptedStorageService>>(),
                builder: (storage) =>
                    buildScreen(EncryptedReviewDraftPersistence(storage)),
              );
            },
          ),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.customerActiveBookings,
      name: 'customer-active-bookings',
      builder: (context, state) => AuthenticatedAppRoute(
        customerOnly: true,
        child: BlocProvider<BookingCubit>(
          create: (_) => sl<BookingCubit>(),
          child: const CustomerActiveBookingsScreen(),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.bookingHistory,
      name: 'booking-history',
      builder: (context, state) => AuthenticatedAppRoute(
        child: BlocProvider<BookingCubit>(
          create: (_) => sl<BookingCubit>(),
          child: const BookingHistoryScreen(),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.providerBookingInbox,
      name: 'provider-booking-inbox',
      builder: (context, state) => AuthenticatedAppRoute(
        providerOnly: true,
        child: BlocProvider<BookingCubit>(
          create: (_) => sl<BookingCubit>(),
          child: const ProviderBookingInboxScreen(),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.providerSchedule,
      name: 'provider-schedule',
      builder: (context, state) => AuthenticatedAppRoute(
        providerOnly: true,
        child: BlocProvider<BookingCubit>(
          create: (_) => sl<BookingCubit>(),
          child: const ProviderScheduleScreen(),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.bookingDetails,
      name: BookingDetailsRoute.name,
      builder: (context, state) {
        final bookingId = state.pathParameters['bookingId'];
        final args = state.extra;
        if (bookingId == null ||
            args is! BookingDetailsRouteArgs ||
            args.bookingId != bookingId) {
          return const AuthenticatedAppRoute(
            child: Scaffold(
              body: Center(child: Text('بيانات الحجز غير متاحة.')),
            ),
          );
        }
        return AuthenticatedAppRoute(
          child: BookingDetailsRouteScreen(args: args),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.providerDetails,
      name: AppRoutes.providerDetailsName,
      builder: (context, state) {
        final providerId = state.pathParameters['providerId'];
        if (providerId == null || providerId.trim().isEmpty) {
          return const AuthenticatedAppRoute(
            child: Scaffold(
              body: AppErrorState(message: 'بيانات مقدم الخدمة غير متاحة.'),
            ),
          );
        }
        final args = state.extra;
        if (args is ProviderDetailsRouteArgs && args.providerId == providerId) {
          return AuthenticatedAppRoute(
            child: ProviderDetailsRouteScreen(args: args),
          );
        }
        return AuthenticatedAppRoute(
          child: Builder(
            builder: (context) {
              final authState = context.watch<AuthCubit>().state;
              final ownerUid =
                  authState.ownerUid ?? authState.account?.accountId;
              if (ownerUid == null || ownerUid.isEmpty) {
                return const Scaffold(
                  body: AppErrorState(message: 'بيانات مقدم الخدمة غير متاحة.'),
                );
              }
              return ProviderDetailsDeepLinkScreen(
                providerId: providerId,
                ownerUid: ownerUid,
              );
            },
          ),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.bookingChat,
      name: AppRoutes.bookingChatName,
      builder: (context, state) {
        final bookingId = state.pathParameters['bookingId'];
        final args = state.extra;
        if (bookingId == null ||
            args is! ChatRouteArgs ||
            args.bookingId != bookingId) {
          return const AuthenticatedAppRoute(
            child: Scaffold(
              body: AppErrorState(message: 'بيانات المحادثة غير متاحة.'),
            ),
          );
        }
        return AuthenticatedAppRoute(child: BookingChatScreen(args: args));
      },
    ),
  ],
);
