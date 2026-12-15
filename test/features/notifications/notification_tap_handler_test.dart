import 'dart:async';

import 'package:fe_alkhedma/features/notifications/application/notification_tap_handler.dart';
import 'package:fe_alkhedma/features/notifications/domain/booking_notification_tap_intent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NotificationTapHandler', () {
    test(
      'parses the launch notification without exposing extra payload data',
      () async {
        final handler = NotificationTapHandler(
          _FakeTapMessageSource(
            initial: {
              'eventType': 'bookingAccepted',
              'bookingId': 'booking-1',
              'notificationId': 'notification-1',
              'address': 'private address',
            },
          ),
        );

        final intent = await handler.getInitialIntent();

        expect(intent?.bookingId, 'booking-1');
        expect(intent?.toRouteArguments().keys, {
          'eventType',
          'bookingId',
          'notificationId',
        });
      },
    );

    test(
      'emits valid notification taps and ignores malformed payloads',
      () async {
        final source = _FakeTapMessageSource();
        final handler = NotificationTapHandler(source);
        final received = <BookingNotificationTapIntent>[];
        final subscription = handler.openedIntents.listen(received.add);

        source.opened.add({
          'eventType': 'bookingRequested',
          'bookingId': 'booking-2',
          'notificationId': 'notification-2',
        });
        source.opened.add({'eventType': 'bookingRequested'});
        await Future<void>.delayed(Duration.zero);

        expect(received, hasLength(1));
        expect(received.single.bookingId, 'booking-2');
        await subscription.cancel();
        await source.close();
      },
    );
  });
}

class _FakeTapMessageSource implements NotificationTapMessageSource {
  _FakeTapMessageSource({this.initial});

  final Map<String, dynamic>? initial;
  final StreamController<Map<String, dynamic>> _openedController =
      StreamController<Map<String, dynamic>>.broadcast();

  StreamController<Map<String, dynamic>> get opened => _openedController;

  @override
  Future<Map<String, dynamic>?> getInitialMessageData() async => initial;

  @override
  Stream<Map<String, dynamic>> get openedMessageData =>
      _openedController.stream;

  Future<void> close() => _openedController.close();
}
