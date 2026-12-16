import 'package:fe_alkhedma/features/notifications/application/firebase_fcm_token_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses the shared Firebase ID-token provider without forcing refresh', () async {
    bool? requestedRefresh;
    final source = FirebaseFcmTokenSource(({required bool forceRefresh}) async {
      requestedRefresh = forceRefresh;
      return 'firebase-id-token';
    });

    expect(await source.getToken(), 'firebase-id-token');
    expect(requestedRefresh, isFalse);
  });

  test('passes through an unavailable Firebase token', () async {
    final source = FirebaseFcmTokenSource(
      ({required bool forceRefresh}) async => null,
    );

    expect(await source.getToken(), isNull);
  });
}
