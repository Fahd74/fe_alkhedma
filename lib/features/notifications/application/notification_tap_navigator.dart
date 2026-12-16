import 'package:go_router/go_router.dart';

import '../domain/booking_details_route.dart';
import '../domain/booking_notification_tap_intent.dart';
import '../presentation/booking_details_route_screen.dart';

abstract interface class NotificationTapDestination {
  void openBooking(BookingNotificationTapIntent intent);
}

class NotificationTapNavigator implements NotificationTapDestination {
  const NotificationTapNavigator({
    required GoRouter router,
    required RestoreSession restoreSession,
    required LoadBookingPage loadBookingPage,
  }) : _router = router,
       _restoreSession = restoreSession,
       _loadBookingPage = loadBookingPage;

  final GoRouter _router;
  final RestoreSession _restoreSession;
  final LoadBookingPage _loadBookingPage;

  @override
  void openBooking(BookingNotificationTapIntent intent) {
    _router.goNamed(
      BookingDetailsRoute.name,
      pathParameters: {'bookingId': intent.bookingId},
      extra: BookingDetailsRouteArgs(
        bookingId: intent.bookingId,
        restoreSession: _restoreSession,
        loadBookingPage: _loadBookingPage,
      ),
    );
  }
}
