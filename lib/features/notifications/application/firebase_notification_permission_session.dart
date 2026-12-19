import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/firebase_app_configuration.dart';
import 'fcm_permission_policy.dart';
import 'notification_permission_login_adapter.dart';

class FirebaseNotificationPermissionSession
    implements NotificationPermissionSession {
  FirebaseNotificationPermissionSession({
    FirebaseMessaging? messaging,
    SharedPreferences? preferences,
  }) : _messaging = messaging,
       _preferences = preferences;

  static const _permissionRequestedKey = 'fcm_permission_prompt_requested';

  FirebaseMessaging? _messaging;
  SharedPreferences? _preferences;
  bool _shouldExplainPermission = false;

  FirebaseMessaging get _instance => _messaging ??= FirebaseMessaging.instance;

  @override
  bool get shouldExplainPermission => _shouldExplainPermission;

  @override
  Future<void> initialize() async {
    if (!FirebaseAppConfiguration.isConfigured) {
      _shouldExplainPermission = false;
      return;
    }
    await FirebaseAppConfiguration.ensureInitialized();
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    _preferences = preferences;
    final settings = await _instance.getNotificationSettings();
    _shouldExplainPermission = FcmPermissionPolicy.canRequest(
      status: settings.authorizationStatus,
      hasRequestedBefore: preferences.getBool(_permissionRequestedKey) ?? false,
    );
  }

  @override
  Future<void> requestPermission() async {
    if (!_shouldExplainPermission) return;
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    _preferences = preferences;
    await preferences.setBool(_permissionRequestedKey, true);
    await _instance.requestPermission(alert: true, badge: true, sound: true);
    await initialize();
  }
}
