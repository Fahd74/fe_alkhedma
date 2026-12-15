import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/notifications/presentation/fcm_poc_screen.dart';
import '../../features/notifications/domain/booking_details_route.dart';
import '../../features/notifications/presentation/booking_details_route_screen.dart';

import '../widgets/app_state_view.dart';

class AppRoutes {
  static const String home = '/';
  static const String fcmPoc = '/fcm-poc';
  static const String bookingDetails = BookingDetailsRoute.pattern;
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
      builder: (context, state) => const _FoundationShellScreen(),
    ),
    GoRoute(
      path: AppRoutes.fcmPoc,
      name: 'fcm-poc',
      builder: (context, state) => const FcmPocScreen(),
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
  ],
);

class _FoundationShellScreen extends StatelessWidget {
  const _FoundationShellScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سوق الخدمات المنزلية')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('تم تهيئة الأساسيات بنجاح'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.pushNamed('fcm-poc'),
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('اختبار إشعارات FCM'),
            ),
          ],
        ),
      ),
    );
  }
}
