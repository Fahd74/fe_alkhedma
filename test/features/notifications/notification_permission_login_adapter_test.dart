import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_permission_login_adapter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  test(
    'persists a declined OS request and does not prompt on later login',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final client = _FakePermissionClient(
        status: AuthorizationStatus.notDetermined,
        requestedStatus: AuthorizationStatus.denied,
      );
      var explanationCount = 0;

      final firstLogin = NotificationPermissionLoginAdapter(
        FirebaseNotificationPermissionSession(
          preferences: preferences,
          client: client,
        ),
      );
      final firstRequest = await firstLogin.onLoginCompleted(
        showExplanation: () async {
          explanationCount++;
          return true;
        },
      );
      final nextLogin = NotificationPermissionLoginAdapter(
        FirebaseNotificationPermissionSession(
          preferences: preferences,
          client: client,
        ),
      );
      final repeatedRequest = await nextLogin.onLoginCompleted(
        showExplanation: () async {
          explanationCount++;
          return true;
        },
      );

      expect(firstRequest, isTrue);
      expect(repeatedRequest, isFalse);
      expect(explanationCount, 1);
      expect(client.requestCount, 1);
    },
  );

  test(
    'does not repeat the contextual explanation after the user defers',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final client = _FakePermissionClient(
        status: AuthorizationStatus.notDetermined,
        requestedStatus: AuthorizationStatus.denied,
      );
      var explanationCount = 0;

      final firstLogin = NotificationPermissionLoginAdapter(
        FirebaseNotificationPermissionSession(
          preferences: preferences,
          client: client,
        ),
      );
      final firstRequest = await firstLogin.onLoginCompleted(
        showExplanation: () async {
          explanationCount++;
          return false;
        },
      );
      final nextLogin = NotificationPermissionLoginAdapter(
        FirebaseNotificationPermissionSession(
          preferences: preferences,
          client: client,
        ),
      );
      final repeatedRequest = await nextLogin.onLoginCompleted(
        showExplanation: () async {
          explanationCount++;
          return true;
        },
      );

      expect(firstRequest, isFalse);
      expect(repeatedRequest, isFalse);
      expect(explanationCount, 1);
      expect(client.requestCount, 0);
    },
  );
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
  Future<void> markExplanationPresented() async {}

  @override
  Future<void> requestPermission() async => permissionRequested = true;
}

class _FakePermissionClient implements NotificationPermissionClient {
  _FakePermissionClient({required this.status, required this.requestedStatus});

  AuthorizationStatus status;
  final AuthorizationStatus requestedStatus;
  int requestCount = 0;

  @override
  Future<AuthorizationStatus> getAuthorizationStatus() async => status;

  @override
  Future<void> requestPermission() async {
    requestCount++;
    status = requestedStatus;
  }
}
