import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fcm_permission_policy.dart';
import 'fcm_poc_cubit.dart';

abstract interface class NotificationPermissionSession {
  Future<void> initialize();
  bool get shouldExplainPermission;
  Future<void> markExplanationPresented();
  Future<void> requestPermission();
}

class FcmPermissionSession implements NotificationPermissionSession {
  const FcmPermissionSession(this._cubit);

  final FcmPocCubit _cubit;

  @override
  Future<void> initialize() => _cubit.initialize();

  @override
  bool get shouldExplainPermission => _cubit.state.canRequestPermission;

  @override
  Future<void> markExplanationPresented() =>
      _cubit.markPermissionExplanationPresented();

  @override
  Future<void> requestPermission() => _cubit.requestPermission();
}

abstract interface class NotificationPermissionClient {
  Future<AuthorizationStatus> getAuthorizationStatus();
  Future<void> requestPermission();
}

class FirebaseNotificationPermissionClient
    implements NotificationPermissionClient {
  FirebaseNotificationPermissionClient({FirebaseMessaging? messaging})
    : _messaging = messaging;

  final FirebaseMessaging? _messaging;

  FirebaseMessaging get _instance => _messaging ?? FirebaseMessaging.instance;

  @override
  Future<AuthorizationStatus> getAuthorizationStatus() async =>
      (await _instance.getNotificationSettings()).authorizationStatus;

  @override
  Future<void> requestPermission() async {
    await _instance.requestPermission(alert: true, badge: true, sound: true);
  }
}

class FirebaseNotificationPermissionSession
    implements NotificationPermissionSession {
  FirebaseNotificationPermissionSession({
    required SharedPreferences preferences,
    NotificationPermissionClient? client,
  }) : _preferences = preferences,
       _client = client ?? FirebaseNotificationPermissionClient();

  final SharedPreferences _preferences;
  final NotificationPermissionClient _client;
  AuthorizationStatus _authorizationStatus = AuthorizationStatus.notDetermined;
  bool _hasRequestedBefore = false;
  bool _explanationPresented = false;
  bool _initialized = false;

  @override
  bool get shouldExplainPermission =>
      _canRequestPermission && !_explanationPresented;

  bool get _canRequestPermission =>
      _initialized &&
      FcmPermissionPolicy.canRequest(
        status: _authorizationStatus,
        hasRequestedBefore: _hasRequestedBefore,
      );

  @override
  Future<void> initialize() async {
    _authorizationStatus = await _client.getAuthorizationStatus();
    _hasRequestedBefore =
        _preferences.getBool(notificationPermissionRequestedPreferenceKey) ??
        false;
    _explanationPresented =
        _preferences.getBool(
          notificationPermissionExplanationPresentedPreferenceKey,
        ) ??
        false;
    _initialized = true;
  }

  @override
  Future<void> markExplanationPresented() async {
    final saved = await _preferences.setBool(
      notificationPermissionExplanationPresentedPreferenceKey,
      true,
    );
    if (!saved) {
      throw StateError('تعذر حفظ حالة شرح إذن الإشعارات.');
    }
    _explanationPresented = true;
  }

  @override
  Future<void> requestPermission() async {
    if (!_canRequestPermission) return;
    final saved = await _preferences.setBool(
      notificationPermissionRequestedPreferenceKey,
      true,
    );
    if (!saved) {
      throw StateError('تعذر حفظ حالة طلب إذن الإشعارات.');
    }
    _hasRequestedBefore = true;
    await _client.requestPermission();
    _authorizationStatus = await _client.getAuthorizationStatus();
  }
}

typedef ShowNotificationPermissionExplanation = Future<bool> Function();

class NotificationPermissionLoginAdapter {
  const NotificationPermissionLoginAdapter(this._session);

  final NotificationPermissionSession _session;

  Future<bool> onLoginCompleted({
    required ShowNotificationPermissionExplanation showExplanation,
  }) async {
    await _session.initialize();
    if (!_session.shouldExplainPermission) return false;
    final accepted = await showExplanation();
    await _session.markExplanationPresented();
    if (!accepted) return false;
    await _session.requestPermission();
    return true;
  }
}
