import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/bookings/application/booking_cubit.dart';
import '../../features/bookings/presentation/bookings_screen.dart';
import '../../features/notifications/presentation/fcm_poc_screen.dart';
import '../../features/provider_setup/presentation/provider_setup_screen.dart';
import '../di/injection_container.dart';
import '../widgets/app_state_view.dart';

class AppRoutes {
  static const String home = '/';
  static const String fcmPoc = '/fcm-poc';
  static const String providerSetup = '/provider-setup';
  static const String bookings = '/bookings';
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
      path: AppRoutes.providerSetup,
      name: 'provider-setup',
      builder: (context, state) => const ProviderSetupRoute(),
    ),
    GoRoute(
      path: AppRoutes.bookings,
      name: 'bookings',
      builder: (context, state) => BlocProvider<BookingsCubit>(
        create: (_) => sl<BookingsCubit>()..load(),
        child: const BookingsScreen(),
      ),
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
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => context.pushNamed('provider-setup'),
              icon: const Icon(Icons.person_outline),
              label: const Text('إعداد ملف مقدم الخدمة'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => context.pushNamed('bookings'),
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('الحجوزات'),
            ),
          ],
        ),
      ),
    );
  }
}
