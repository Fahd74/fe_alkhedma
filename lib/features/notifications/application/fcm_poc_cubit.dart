import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fcm_permission_policy.dart';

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
    return '${value.substring(0, 6)}â€¦${value.substring(value.length - 6)}';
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
  FcmPocCubit({FirebaseMessaging? messaging, SharedPreferences? preferences})
    : _messaging = messaging,
      _preferences = preferences,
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
          errorMessage: 'ØªØ¹Ø°Ø± ØªÙ‡ÙŠØ¦Ø© Firebase. Ø±Ø§Ø¬Ø¹ Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª ØªØ·Ø¨ÙŠÙ‚ Android.',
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
          errorMessage: 'ØªØ¹Ø°Ø± Ù‚Ø±Ø§Ø¡Ø© Ø­Ø§Ù„Ø© Ø¥Ø°Ù† Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª.',
        ),
      );
    }
  }

  Future<void> refreshPermissionState() async {
    if (_messaging == null || !state.isConfigured) return;
    try {
      await _refreshState();
    } catch (_) {
      emit(state.copyWith(errorMessage: 'ØªØ¹Ø°Ø± ØªØ­Ø¯ÙŠØ« Ø­Ø§Ù„Ø© Ø¥Ø°Ù† Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª.'));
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
      // Keep the PoC aligned with the Backend's current `fcmToken` contract.
      // ignore: deprecated_member_use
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
          messageTitle: message.notification?.title ?? 'Ø¥Ø´Ø¹Ø§Ø± ØªØ¬Ø±ÙŠØ¨ÙŠ',
          messageBody:
              message.notification?.body ?? 'ÙˆØµÙ„Øª Ø±Ø³Ø§Ù„Ø© Ø¨ÙŠØ§Ù†Ø§Øª Ù…Ù† FCM.',
        ),
      );
    });
    // ignore: deprecated_member_use
    _tokenSubscription ??= _messaging!.onTokenRefresh.listen((token) {
      emit(state.copyWith(token: token));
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
  }vó[h‘éì¶»§q«^v—5G'VRÀÐ¢“°Ð¢W‡V7B€Ð¢&VfW&Væ6W2ævWE7G&–ær„Æö6ÄFWf–6T–E7F÷&Rç7F÷&vT¶W’’ÀÐ¢–ç7FÆÆF–öä–BÀÐ¢“°Ð¢W‡V7B†v—B&VÆöFVE7F÷&RævWD÷$7&VFR‚’Â–ç7FÆÆF–öä–B“°Ð¢ÒÀÐ¢“°Ð Ð¢FW7B€Ð¢v6öÆW66W26öæ7W'&VçB&WVW7G2FòöæRW'6—7FVB–ç7FÆÆF–öâ”BrÀÐ¢‚’7–æ2°Ð¢f–æÂ&VfW&Væ6W2Òv—B6†&VE&VfW&Væ6W2ævWD–ç7Fæ6R‚“°Ð¢6öç7B–ç7FÆÆF–öä–BÒsFfCƒFCBÓsC#ÓFCc‚Óƒ#rÓCC“†FCƒSFC3s°Ð¢f"vVæW&F–öä6÷VçBÒ°Ð¢f–æÂ7F÷&RÒÆö6ÄFWf–6T–E7F÷&R€Ð¢&VfW&Væ6W3¢&VfW&Væ6W2ÀÐ¢vVæW&FT–C¢‚’°Ð¢vVæW&F–öä6÷VçB²³°Ð¢&WGW&â–ç7FÆÆF–öä–C°Ð¢ÒÀÐ¢“°Ð Ð¢f–æÂ–G2Òv—BgWGW&Rçv—B…°Ð¢7F÷&RævWD÷$7&VFR‚’ÀÐ¢7F÷&RævWD÷$7&VFR‚’ÀÐ¢7F÷&RævWD÷$7&VFR‚’ÀÐ¢Ò“°Ð Ð¢W‡V7B†–G2ÂWfW'”VÆVÖVçB†–ç7FÆÆF–öä–B’“°Ð¢W‡V7B†vVæW&F–öä6÷VçBÂ“°Ð¢W‡V7B€Ð¢&VfW&Væ6W2ævWE7G&–ær„Æö6ÄFWf–6T–E7F÷&Rç7F÷&vT¶W’’ÀÐ¢–ç7FÆÆF–öä–BÀÐ¢“°Ð¢ÒÀÐ¢“°Ð§ÐÐ