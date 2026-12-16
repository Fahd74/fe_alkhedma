import 'package:fe_alkhedma/features/notifications/application/firebase_fcm_token_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the FCM device token from Firebase Messaging', () async {
    final client = _FakeFirebaseMessagingTokenClient(
      token: 'fcm-device-token',
      tokenRefreshes: const Stream.empty(),
    );
    final source = FirebaseFcmTokenSource(client: client);

    expect(await source.getToken(), 'fcm-device-token');
    expect(client.getTokenCalls, 1);
  });

  test(
    'exposes FCM token refreshes and preserves an unavailable token',
    () async {
      final client = _FakeFirebaseMessagingTokenClient(
        token: null,
        tokenRefreshes: Stream.value('refreshed-fcm-device-token'),
      );
      final source = FirebaseFcmTokenSource(client: client);

      expect(await source.getToken(), isNull);
      expect(await source.onTokenRefresh.first, 'refreshed-fcm-device-token');
    },
  );
}

class _FakeFirebaseMessagingTokenClient
    implements FirebaseMessagingTokenClient {
  _FakeFirebaseMessagingTokenClient({
    required this.token,
    required this.tokenRefreshes,
  });

  final String? token;
  final Stream<String> tokenRefreshes;
  int getTokenCalls = 0;

  @override
  Future<String?> getToken() async {
    getTokenCalls++;
    return token;
  }

  @override
  Stream<String> get onTokenRefresh => tokenRefreshes;
}
