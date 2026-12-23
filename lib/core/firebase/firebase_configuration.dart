import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class FirebaseConfiguration {
  const FirebaseConfiguration._();

  static bool _firestoreConfigured = false;

  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );

  static FirebaseOptions? get options {
    if (_apiKey.isEmpty ||
        _appId.isEmpty ||
        _projectId.isEmpty ||
        _messagingSenderId.isEmpty) {
      return null;
    }

    return const FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      projectId: _projectId,
      messagingSenderId: _messagingSenderId,
    );
  }

  static bool get isInitialized => Firebase.apps.isNotEmpty;

  static bool get isConfigured => isInitialized || options != null;

  static Future<bool> initialize() => initializeWith(
    configuredOptions: options,
    isInitializedCheck: () => Firebase.apps.isNotEmpty,
    initializeApp: (configuredOptions) => configuredOptions != null
        ? Firebase.initializeApp(options: configuredOptions)
        : Firebase.initializeApp(),
    configureFirestore: () {
      if (_firestoreConfigured) return;
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );
      _firestoreConfigured = true;
    },
  );

  @visibleForTesting
  static Future<bool> initializeWith({
    required FirebaseOptions? configuredOptions,
    required bool Function() isInitializedCheck,
    required Future<Object?> Function(FirebaseOptions? options) initializeApp,
    required void Function() configureFirestore,
  }) async {
    try {
      if (!isInitializedCheck()) {
        await initializeApp(configuredOptions);
      }
      if (!isInitializedCheck()) {
        return false;
      }
      configureFirestore();
      return true;
    } catch (_) {
      return false;
    }
  }
}
