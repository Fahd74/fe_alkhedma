import 'package:firebase_messaging/firebase_messaging.dart';

const notificationPermissionRequestedPreferenceKey =
    'fcm_permission_prompt_requested';
const notificationPermissionExplanationPresentedPreferenceKey =
    'fcm_permission_explanation_presented';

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
