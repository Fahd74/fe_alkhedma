import 'dart:async';

import 'package:fe_alkhedma/features/notifications/application/notification_tap_coordinator.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_tap_handler.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_tap_navigator.dart';
import 'package:fe_alkhedma/features/notifications/domain/booking_notification_tap_intent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('routes the launch tap and later opened-app taps', () async {
    final source = _FakeSource(
      initial: {
        'eventType': 'bookingAccepted',
        'bookingId': 'booking-1',
        'notificationId': 'notification-1',
      },
    );
    final destination = _FakeDestination();
    final coordinator = NotificationTapCoordinator(
      handler: NotificationTapHandler(source),
      destination: destination,
    );

    await coordinator.start();
    source.opened.add({
      'eventType': 'bookingRequested',
      'bookingId': 'booking-2',
      'notificationId': 'notification-2',
    });
    await Future<void>.delayed(Duration.zero);
    await coordinator.close();
    await source.opened.close();

    expect(destination.bookingIds, ['booking-1', 'booking-2']);
  });

  test('openIntent routes a foreground banner tap immediately', () {
    final destination = _FakeDestination();
    final coordinator = NotificationTapCoordinator(
      handler: NotificationTapHandler(_FakeSource(initial: const {})),
      destination: destination,
    );
    coordinator.openIntent(
      const BookingNotificationTapIntent(
        eventType: 'offerSubmitted',
        bookingId: 'booking-3',
        notificationId: 'notification-3',
      ),
    );
    expect(destination.bookingIds, ['booking-3']);
  });
}

class _FakeSource implements NotificationTapMessageSource {
  _FakeSource({required this.initial});

  final Map<String, dynamic> initial;
  final opened = StreamController<Map<String, dynamic>>();

  @override
  Future<Map<String, dynamic>?> getInitialMessageData() async => initial;

  @override
  Stream<Map<String, dynamic>> get openedMessageData => opened.stream;
}

class _FakeDestination implements NotificationTapDestination {
  final bookingIds = <String>[];

  @override
  void openBooking(BookingNotificationTapIntent intent) {
    bookingIds.add(intent.bookingId);
  }
}
