import 'package:firebase_messaging/firebase_messaging.dart';

import 'notification_registration_coordinator.dart';

abstract interface class FirebaseMessagingTokenClient {
  Future<String?> getToken();

  Stream<String> get onTokenRefresh;
}

class PluginFirebaseMessagingTokenClient
    implements FirebaseMessagingTokenClient {
  const PluginFirebaseMessagingTokenClient({FirebaseMessaging? messaging})
    : _messaging = messaging;

  final FirebaseMessaging? _messaging;

  FirebaseMessaging get _instance => _messaging ?? FirebaseMessaging.instance;

  @override
  // ignore: deprecated_member_use
  Future<String?> getToken() => _instance.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _instance.onTokenRefresh;
}

/// Reads the installation's FCM token through Firebase Messaging.
///
/// Firebase ID tokens remain in the shared Auth/API layer and are attached to
/// the registration request's Authorization header by the API client.
/// The Backend contract currently requires an FCM registration token; migrate
/// to Firebase Installation IDs only with a coordinated Backend/API change.
class FirebaseFcmTokenSource implements FcmTokenSource {
  FirebaseFcmTokenSource({FirebaseMessagingTokenClient? client})
    : _client = client ?? const PluginFirebaseMessagingTokenClient();

  final FirebaseMessagingTokenClient _client;

  @override
  Future<String?> getToken() => _client.getToken();

  @override
  Stream<String> get onTokenRefresh => _client.onTokenRefresh;
}
