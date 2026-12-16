import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fcm_permission_policy.dart';
import 'notification_registration_coordinator.dart';

class FcmPocState {
  const FcmPocState({
    this.isLoading = true,
    this.isConfigured = false,
    this.hasRequestedPermission = false,
    this.authorizationStatus = AuthorizationStatus.notDetermined,
    this.token,
    this.messageTitle,
    this.messageBody,
    this.errorMessage,
  });

  final bool isLoading;
  final bool isConfigured;
  final bool hasRequestedPermission;
  final AuthorizationStatus authorizationStatus;
  final String? token;
  final String? messageTitle;
  final String? messageBody;
  final String? errorMessage;

  bool get canRequestPermission =>
      isConfigured &&
      !isLoading &&
      FcmPermissionPolicy.canRequest(
        status: authorizationStatus,
        hasRequestedBefore: hasRequestedPermission,
      );

  bool get hasNotificationPermission =>
      authorizationStatus == AuthorizationStatus.authorized ||
      authorizationStatus == AuthorizationStatus.provisional;

  String? get maskedToken {
    final value = token;
    if (value == null || value.length < 12) return null;
    return '${value.substring(0, 6)}…${value.substring(value.length - 6)}';
  }

  FcmPocState copyWith({
    bool? isLoading,
    bool? isConfigured,
    bool? hasRequestedPermission,
    AuthorizationStatus? authorizationStatus,
    String? token,
    bool clearToken = false,
    String? messageTitle,
    String? messageBody,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FcmPocState(
      isLoading: isLoading ?? this.isLoading,
      isConfigured: isConfigured ?? this.isConfigured,
      hasRequestedPermission:
          hasRequestedPermission ?? this.hasRequestedPermission,
      authorizationStatus: authorizationStatus ?? this.authorizationStatus,
      token: clearToken ? null : token ?? this.token,
      messageTitle: messageTitle ?? this.messageTitle,
      messageBody: messageBody ?? this.messageBody,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class FcmPocCubit extends Cubit<FcmPocState> {
  FcmPocCubit({
    FirebaseMessaging? messaging,
    SharedPreferences? preferences,
    NotificationRegistrationCoordinator? registrationCoordinator,
  })
    : _messaging = messaging,
      _preferences = preferences,
      _registrationCoordinator = registrationCoordinator,
      super(const FcmPocState());

  static const _permissionRequestedKey = 'fcm_permission_prompt_requested';
  static const _firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const _firebaseMessagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );

  FirebaseMessaging? _messaging;
  SharedPreferences? _preferences;
  final NotificationRegistrationCoordinator? _registrationCoordinator;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<String>? _tokenSubscription;

  Future<void> initialize() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final options = _firebaseOptions;
    if (options == null) {
      emit(state.copyWith(isLoading: false, isConfigured: false));
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: options);
      }
      _messaging ??= FirebaseMessaging.instance;
      _preferences ??= await SharedPreferences.getInstance();
      await _refreshState();
      _listenForMessages();
      emit(state.copyWith(isLoading: false, isConfigured: true));
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          isConfigured: true,
          errorMessage: 'تعذر تهيئة Firebase. راجع إعدادات تطبيق Android.',
        ),
      );
    }
  }

  Future<void> requestPermission() async {
    final messaging = _messaging;
    if (messaging == null || !state.canRequestPermission) return;

    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final preferences = _preferences ?? await SharedPreferences.getInstance();
      _preferences = preferences;
      await preferences.setBool(_permissionRequestedKey, true);
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await _refreshState();
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          hasRequestedPermission: true,
          errorMessage: 'تعذر قراءة حالة إذن الإشعارات.',
        ),
      );
    }
  }

  Future<void> refreshPermissionState() async {
    if (_messaging == null || !state.isConfigured) return;
    try {
      await _refreshState();
    } catch (_) {
      emit(state.copyWith(errorMessage: 'تعذر تحديث حالة إذن الإشعارات.'));
    }
  }

  Future<void> _refreshState() async {
    final messaging = _messaging!;
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    _preferences = preferences;
    final settings = await messaging.getNotificationSettings();
    final hasRequestedBefore =
        preferences.getBool(_permissionRequestedKey) ?? false;
    String? token;
    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      token = await messaging.getToken();
    }

    emit(
      state.copyWith(
        isLoading: false,
        isConfigured: true,
        hasRequestedPermission: hasRequestedBefore,
        authorizationStatus: settings.authorizationStatus,
        token: token,
        clearToken: token == null,
        clearError: true,
      ),
    );
  }

  void _listenForMessages() {
    _messageSubscription ??= FirebaseMessaging.onMessage.listen((message) {
      emit(
        state.copyWith(
          messageTitle: message.notification?.title ?? 'إشعار تجريبي',
          messageBody:
              message.notification?.body ?? 'وصلت رسالة بيانات من FCM.',
        ),
      );
    });
    _tokenSubscription ??= _messaging!.onTokenRefresh.listen((token) {
      emit(state.copyWith(token: token));
      final registration = _registrationCoordinator;
      if (registration != null) {
        unawaited(registration.registerTokenIfAuthenticated(token));
      }
    });
  }

  static FirebaseOptions? get _firebaseOptions {
    if (_firebaseApiKey.isEmpty ||
        _firebaseAppId.isEmpty ||
        _firebaseProjectId.isEmpty ||
        _firebaseMessagingSenderId.isEmpty) {
      return null;
    }
    return const FirebaseOptions(
      apiKey: _firebaseApiKey,
      appId: _firebaseAppId,
      projectId: _firebaseProjectId,
      messagingSenderId: _firebaseMessagingSenderId,
    );
  }

  @override
  Future<void> close() async {
    await _messageSubscription?.cancel();
    await _tokenSubscription?.cancel();
    await super.close();
  }
}
