import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/booking/presentation/booking_request_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/authentication/presentation/auth_gate_screen.dart';
import '../../features/authentication/presentation/otp_screens.dart';
import '../../features/authentication/presentation/registration_screen.dart';
import '../../features/authentication/presentation/sign_in_screen.dart';
import '../../features/notifications/domain/booking_details_route.dart';
import '../../features/notifications/presentation/booking_details_route_screen.dart';
import '../../features/notifications/presentation/fcm_poc_screen.dart';
import '../../features/provider_setup/presentation/provider_setup_screen.dart';

import '../widgets/app_state_view.dart';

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
  static const String bookingDetails = BookingDetailsRoute.pattern;
  static const String bookingChat = '/bookings/:bookingId/chat';
  static const String bookingChatName = 'booking-chat';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  errorBuilder: (context, state) => const Scaffold(
    body: AppErrorState(message: 'الصفحة المطلوبة غير متاحة.'),
  ),
  routes: [
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => const AuthGateScreen(),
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
          return const Scaffold(
            body: AppErrorState(message: 'بيانات طلب الحجز غير متاحة.'),
          );
        }
        return BookingRequestScreen(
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
        );
      },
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
          return const Scaffold(
            body: Center(child: Text('بيانات الحجز غير متاحة.')),
          );
        }
        return BookingDetailsRouteScreen(args: args);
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
          return const Scaffold(
            body: AppErrorState(message: 'بيانات المحادثة غير متاحة.'),
          );
        }
        return BookingChatScreen(args: args);
      },
    ),
  ],
);
