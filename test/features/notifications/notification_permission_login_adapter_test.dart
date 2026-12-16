import 'package:fe_alkhedma/features/notifications/application/notification_permission_login_adapter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shows explanation then requests permission after login', () async {
    final session = _FakePermissionSession(shouldExplain: true);
    final adapter = NotificationPermissionLoginAdapter(session);
    var explanationShown = false;

    final requested = await adapter.onLoginCompleted(
      showExplanation: () async {
        explanationShown = true;
        return true;
      },
    );

    expect(requested, isTrue);
    expect(session.initialized, isTrue);
    expect(explanationShown, isTrue);
    expect(session.permissionRequested, isTrue);
  });

  test('does not request when the user declines the explanation', () async {
    final session = _FakePermissionSession(shouldExplain: true);
    final adapter = NotificationPermissionLoginAdapter(session);

    final requested = await adapter.onLoginCompleted(
      showExplanation: () async => false,
    );

    expect(requested, isFalse);
    expect(session.permissionRequested, isFalse);
  });

  test('does not show or request again after the policy blocks it', () async {
    final session = _FakePermissionSession(shouldExplain: false);
    final adapter = NotificationPermissionLoginAdapter(session);
    var explanationShown = false;

    final requested = await adapter.onLoginCompleted(
      showExplanation: () async {
        explanationShown = true;
        return true;
      },
    );

    expect(requested, isFalse);
    expect(explanationShown, isFalse);
    expect(session.permissionRequested, isFalse);
  });
}

class _FakePermissionSession implements NotificationPermissionSession {
  _FakePermissionSession({required this.shouldExplain});

  final bool shouldExplain;
  bool initialized = false;
  bool permissionRequested = false;

  @override
  Future<void> initialize() async => initialized = true;

  @override
  bool get shouldExplainPermission => shouldExplain;

  @override
  Future<void> requestPermission() async => permissionRequested = true;
}
