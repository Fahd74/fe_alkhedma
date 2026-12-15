import 'package:firebase_messaging/firebase_messaging.dart';

import '../domain/booking_notification_tap_intent.dart';

abstract interface class NotificationTapMessageSource {
  Future<Map<String, dynamic>?> getInitialMessageData();
  Stream<Map<String, dynamic>> get openedMessageData;
}

class FirebaseNotificationTapMessageSource
    implements NotificationTapMessageSource {
  const FirebaseNotificationTapMessageSource(this._messaging);

  final FirebaseMessaging _messaging;

  @override
  Future<Map<String, dynamic>?> getInitialMessageData() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : Map<String, dynamic>.from(message.data);
  }

  @override
  Stream<Map<String, dynamic>> get openedMessageData => FirebaseMessaging
      .onMessageOpenedApp
      .map((message) => Map<String, dynamic>.from(message.data));
}

class NotificationTapHandler {
  const NotificationTapHandler(this._source);

  final NotificationTapMessageSource _source;

  Future<BookingNotificationTapIntent?> getInitialIntent() async {
    final data = await _source.getInitialMessageData();
    return data == null ? null : BookingNotificationTapIntent.tryParse(data);
  }

  Stream<BookingNotificationTapIntent> get openedIntents => _source
      .openedMessageData
      .map(BookingNotificationTapIntent.tryParse)
      .where((intent) => intent != null)
      .cast<BookingNotificationTapIntent>();
}
