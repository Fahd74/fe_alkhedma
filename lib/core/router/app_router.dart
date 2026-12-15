import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/bookings/application/provider_booking_cubit.dart';
import '../../features/bookings/data/bookings_repository.dart';
import '../../features/bookings/domain/booking_models.dart';
import '../../features/bookings/presentation/booking_details_screen.dart';
import '../../features/bookings/presentation/customer_booking_request_screen.dart';
import '../../features/bookings/presentation/customer_bookings_screen.dart';
import '../../features/bookings/presentation/provider_booking_requests_screen.dart';
import '../../features/notifications/presentation/fcm_poc_screen.dart';
import '../network/api_client.dart';

class AppRoutes {
  static const String home = '/';
  static const String fcmPoc = '/fcm-poc';
  static const String customerBookingRequest = '/bookings/new';
  static const String customerBookings = '/bookings/me';
  static const String bookingDetails = '/bookings/details';
  static const String providerBookings = '/provider/bookings';
}

ApiClient _buildApiClient() {
  const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.alkhedma.example.com',
  );
  return ApiClient(baseUrl: baseUrl);
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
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
      path: AppRoutes.customerBookingRequest,
      name: 'customerBookingRequest',
      builder: (context, state) => BlocProvider(
        create: (_) => ProviderBookingCubit(
          ApiBookingsRepository(_buildApiClient()),
          initialRole: BookingUserRole.customer,
        ),
        child: const CustomerBookingRequestScreen(
          providerId: 'provider_demo',
          providerServiceId: 'service_demo',
          serviceTitle: 'صيانة عامة',
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.customerBookings,
      name: 'customerBookings',
      builder: (context, state) => BlocProvider(
        create: (_) => ProviderBookingCubit(
          ApiBookingsRepository(_buildApiClient()),
          initialRole: BookingUserRole.customer,
        ),
        child: CustomerBookingsScreen(
          onCreateNewBooking: () => context.pushNamed('customerBookingRequest'),
          onOpenBookingDetails: (booking) => context.pushNamed(
            'bookingDetails',
            queryParameters: {'bookingId': booking.id},
          ),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.bookingDetails,
      name: 'bookingDetails',
      builder: (context, state) => BlocProvider(
        create: (_) => ProviderBookingCubit(
          ApiBookingsRepository(_buildApiClient()),
        ),
        child: BookingDetailsScreen(
          bookingId: state.uri.queryParameters['bookingId'],
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.providerBookings,
      name: 'providerBookings',
      builder: (context, state) => BlocProvider(
        create: (_) => ProviderBookingCubit(
          ApiBookingsRepository(_buildApiClient()),
          initialRole: BookingUserRole.provider,
        ),
        child: ProviderBookingRequestsScreen(
          onOpenBookingDetails: (booking) => context.pushNamed(
            'bookingDetails',
            queryParameters: {'bookingId': booking.id},
          ),
        ),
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
              onPressed: () => context.pushNamed('customerBookingRequest'),
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('طلب حجز جديد (FL-BOOK-01)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => context.pushNamed('customerBookings'),
              child: const Text('حجوزاتي'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => context.pushNamed('providerBookings'),
              child: const Text('إدارة حجوزات مقدم الخدمة (FL-BOOK-02)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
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