import 'package:fe_alkhedma/features/notifications/domain/booking_notification_tap_intent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BookingNotificationTapIntent', () {
    test('keeps only the approved routing identifiers', () {
      final intent = BookingNotificationTapIntent.tryParse({
        'eventType': 'bookingRequested',
        'bookingId': 'booking-123',
        'notificationId': 'notification-456',
        'description': 'private booking details',
        'address': 'private address',
      });

      expect(intent, isNotNull);
      expect(intent!.toRouteArguments(), {
        'eventType': 'bookingRequested',
        'bookingId': 'booking-123',
        'notificationId': 'notification-456',
      });
      expect(intent.toRouteArguments(), isNot(contains('description')));
      expect(intent.toRouteArguments(), isNot(contains('address')));
    });

    test('rejects payloads missing any approved routing identifier', () {
      expect(
        BookingNotificationTapIntent.tryParse({
          'eventType': 'bookingRequested',
          'bookingId': 'booking-123',
        }),
        isNull,
      );
      expect(
        BookingNotificationTapIntent.tryParse({
          'eventType': ' ',
          'bookingId': 'booking-123',
          'notificationId': 'notification-456',
        }),
        isNull,
      );
    });
  });
}
