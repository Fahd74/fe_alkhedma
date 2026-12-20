import 'dart:async';

import '../domain/booking_notification_tap_intent.dart';
import 'notification_tap_handler.dart';
import 'notification_tap_navigator.dart';

class NotificationTapCoordinator {
  NotificationTapCoordinator({
    required NotificationTapHandler handler,
    required NotificationTapDestination destination,
  }) : _handler = handler,
       _destination = destination;

  final NotificationTapHandler _handler;
  final NotificationTapDestination _destination;
  StreamSubscription<BookingNotificationTapIntent>? _subscription;

  Future<void> start() async {
    final initialIntent = await _handler.getInitialIntent();
    if (initialIntent != null) _destination.openBooking(initialIntent);
    _subscription ??= _handler.openedIntents.listen(_destination.openBooking);
  }

  void openIntent(BookingNotificationTapIntent intent) {
    _destination.openBooking(intent);
  }

  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
