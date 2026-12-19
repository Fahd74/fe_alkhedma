import 'package:fe_alkhedma/features/notifications/application/notification_tap_navigator.dart';
import 'package:fe_alkhedma/features/notifications/domain/booking_details_route.dart';
import 'package:fe_alkhedma/features/notifications/domain/booking_notification_tap_intent.dart';
import 'package:fe_alkhedma/features/notifications/presentation/booking_details_route_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('notification tap opens the current Booking destination', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: BookingDetailsRoute.pattern,
          name: BookingDetailsRoute.name,
          builder: (context, state) {
            final args = state.extra! as BookingDetailsRouteArgs;
            return Text('booking:${args.bookingId}');
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    final navigator = NotificationTapNavigator(
      router: router,
      restoreSession: () async {},
      loadBookingPage: (bookingId) async => Text('booking:$bookingId'),
    );
    navigator.openBooking(
      const BookingNotificationTapIntent(
        eventType: 'bookingAccepted',
        bookingId: 'booking-7',
        notificationId: 'notification-2',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('booking:booking-7'), findsOneWidget);
  });
}
