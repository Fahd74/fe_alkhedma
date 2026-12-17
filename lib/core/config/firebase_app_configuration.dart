import 'package:firebase_core/firebase_core.dart';

class FirebaseAppConfigurationException implements Exception {
  const FirebaseAppConfigurationException();
}

abstract final class FirebaseAppConfiguration {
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

  static bool get isConfigured => options != null;

  static Future<void> ensureInitialized() async {
    final configuredOptions = options;
    if (configuredOptions == null) {
      throw const FirebaseAppConfigurationException();
    }
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: configuredOptions);
    }
  }
}
