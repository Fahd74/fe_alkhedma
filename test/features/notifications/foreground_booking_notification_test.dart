import 'package:fe_alkhedma/features/notifications/application/foreground_booking_notification.dart';
import 'package:fe_alkhedma/features/notifications/domain/booking_notification_tap_intent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('approved event allowlist', () {
    test('accepts every backend-approved booking event type', () {
      for (final eventType in approvedBookingNotificationEventTypes) {
        final intent = BookingNotificationTapIntent.tryParse({
          'eventType': eventType,
          'bookingId': 'booking-1',
          'notificationId': 'notification-1',
        });
        expect(intent, isNotNull, reason: eventType);
      }
      expect(approvedBookingNotificationEventTypes, hasLength(11));
    });

    test('rejects chat, unknown and differently-cased event types', () {
      for (final eventType in [
        'chatMessage',
        'chatMessageSent',
        'bookingDeleted',
        'BookingAccepted',
        ' bookingAccepted ',
        '',
      ]) {
        expect(
          BookingNotificationTapIntent.tryParse({
            'eventType': eventType,
            'bookingId': 'booking-1',
            'notificationId': 'notification-1',
          }),
          isNull,
          reason: eventType,
        );
      }
    });

    test('trims routing identifiers and strips non-allowlisted keys', () {
      final intent = BookingNotificationTapIntent.tryParse({
        'eventType': 'bookingAccepted',
        'bookingId': ' booking-1 ',
        'notificationId': ' notification-1 ',
        'address': 'private address',
      });
      expect(intent!.toRouteArguments(), {
        'eventType': 'bookingAccepted',
        'bookingId': 'booking-1',
        'notificationId': 'notification-1',
      });
    });
  });

  group('foreground presentation', () {
    Future<GlobalKey<ScaffoldMessengerState>> pumpMessenger(
      WidgetTester tester,
    ) async {
      final key = GlobalKey<ScaffoldMessengerState>();
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: key,
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );
      return key;
    }

    testWidgets('shows generic text and عرض action for approved event', (
      tester,
    ) async {
      final key = await pumpMessenger(tester);
      BookingNotificationTapIntent? opened;
      final shown = showForegroundBookingNotification(
        data: const {
          'eventType': 'offerSubmitted',
          'bookingId': 'booking-9',
          'notificationId': 'notification-9',
        },
        messenger: key.currentState,
        onOpen: (intent) => opened = intent,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(shown, isTrue);
      expect(find.text(foregroundBookingNotificationText), findsOneWidget);
      await tester.tap(find.text('عرض'), warnIfMissed: false);
      await tester.pump();
      expect(opened?.bookingId, 'booking-9');
    });

    testWidgets('shows nothing for chat or unknown events', (tester) async {
      final key = await pumpMessenger(tester);
      for (final eventType in ['chatMessage', 'somethingElse']) {
        final shown = showForegroundBookingNotification(
          data: {
            'eventType': eventType,
            'bookingId': 'booking-9',
            'notificationId': 'notification-9',
          },
          messenger: key.currentState,
          onOpen: (_) => fail('must not open'),
        );
        expect(shown, isFalse);
      }
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('returns false without a messenger', (tester) async {
      expect(
        showForegroundBookingNotification(
          data: const {
            'eventType': 'bookingAccepted',
            'bookingId': 'booking-9',
            'notificationId': 'notification-9',
          },
          messenger: null,
          onOpen: (_) => fail('must not open'),
        ),
        isFalse,
      );
    });
  });

  group('background handling', () {
    test('initializes Firebase only for approved events', () async {
      var initializeCalls = 0;
      Future<void> initialize() async => initializeCalls++;

      expect(
        await handleBackgroundBookingNotification(
          data: const {
            'eventType': 'bookingCancelled',
            'bookingId': 'booking-1',
            'notificationId': 'notification-1',
          },
          initializeFirebase: initialize,
        ),
        isTrue,
      );
      expect(
        await handleBackgroundBookingNotification(
          data: const {
            'eventType': 'chatMessage',
            'bookingId': 'booking-1',
            'notificationId': 'notification-1',
          },
          initializeFirebase: initialize,
        ),
        isFalse,
      );
      expect(initializeCalls, 1);
    });

    test('swallows Firebase initialization failures', () async {
      expect(
        await handleBackgroundBookingNotification(
          data: const {
            'eventType': 'bookingAccepted',
            'bookingId': 'booking-1',
            'notificationId': 'notification-1',
          },
          initializeFirebase: () async => throw StateError('no firebase'),
        ),
        isFalse,
      );
    });
  });
}
