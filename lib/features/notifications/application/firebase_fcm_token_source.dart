import '../../../core/network/auth_token_interceptor.dart';
import 'notification_registration_coordinator.dart';

/// Adapts the shared SH-API-02 Firebase ID-token provider to notifications.
///
/// Firebase Auth ownership stays in the shared authentication/API layer. This
/// feature only requests the current ID token when it needs to register FCM.
class FirebaseFcmTokenSource implements FcmTokenSource {
  const FirebaseFcmTokenSource(this._tokenProvider);

  final TokenProvider _tokenProvider;

  @override
  Future<String?> getToken() => _tokenProvider(forceRefresh: false);
}
