import 'package:firebase_messaging/firebase_messaging.dart';

class FcmPermissionPolicy {
  const FcmPermissionPolicy._();

  static bool canRequest({
    required AuthorizationStatus status,
    required bool hasRequestedBefore,
  }) {
    if (hasRequestedBefore) return false;

    return status != AuthorizationStatus.authorized &&
        status != AuthorizationStatus.provisional;
  }
}
