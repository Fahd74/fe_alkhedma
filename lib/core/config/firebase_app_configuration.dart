import 'package:firebase_core/firebase_core.dart';

import '../firebase/firebase_configuration.dart';

class FirebaseAppConfigurationException implements Exception {
  const FirebaseAppConfigurationException();
}

abstract final class FirebaseAppConfiguration {
  static FirebaseOptions? get options => FirebaseConfiguration.options;

  static bool get isConfigured => FirebaseConfiguration.isConfigured;

  static Future<void> ensureInitialized() async {
    final initialized = await FirebaseConfiguration.initialize();
    if (!initialized) {
      throw const FirebaseAppConfigurationException();
    }
  }
}
