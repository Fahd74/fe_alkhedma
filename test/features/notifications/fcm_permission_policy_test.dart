import 'package:fe_alkhedma/features/notifications/application/fcm_permission_policy.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FcmPermissionPolicy', () {
    test('allows one explicit request when no prior request is recorded', () {
      expect(
        FcmPermissionPolicy.canRequest(
          status: AuthorizationStatus.denied,
          hasRequestedBefore: false,
        ),
        isTrue,
      );
    });

    test('blocks another request after a prior denial', () {
      expect(
        FcmPermissionPolicy.canRequest(
          status: AuthorizationStatus.denied,
          hasRequestedBefore: true,
        ),
        isFalse,
      );
    });

    test('does not request again when permission is already granted', () {
      expect(
        FcmPermissionPolicy.canRequest(
          status: AuthorizationStatus.authorized,
          hasRequestedBefore: false,
        ),
        isFalse,
      );
    });
  });
}
