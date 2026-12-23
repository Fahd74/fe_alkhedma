import 'package:fe_alkhedma/core/config/firebase_app_configuration.dart';
import 'package:fe_alkhedma/core/firebase/firebase_configuration.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const testOptions = FirebaseOptions(
    apiKey: 'test-api-key',
    appId: '1:000000000000:android:0000000000000000000000',
    projectId: 'demo-fe-alkhedma',
    messagingSenderId: '000000000000',
  );

  group('FirebaseConfiguration.initializeWith', () {
    test('initializes with explicit options and configures Firestore', () async {
      var initialized = false;
      var firestoreConfigured = false;
      FirebaseOptions? receivedOptions;

      final result = await FirebaseConfiguration.initializeWith(
        configuredOptions: testOptions,
        isInitializedCheck: () => initialized,
        initializeApp: (options) async {
          receivedOptions = options;
          initialized = true;
          return null;
        },
        configureFirestore: () => firestoreConfigured = true,
      );

      expect(result, isTrue);
      expect(receivedOptions, testOptions);
      expect(firestoreConfigured, isTrue);
    });

    test(
      'falls back to default native configuration when dart-define options are null',
      () async {
        var initialized = false;
        var firestoreConfigured = false;
        var calledWithNull = false;

        final result = await FirebaseConfiguration.initializeWith(
          configuredOptions: null,
          isInitializedCheck: () => initialized,
          initializeApp: (options) async {
            calledWithNull = options == null;
            initialized = true;
            return null;
          },
          configureFirestore: () => firestoreConfigured = true,
        );

        expect(result, isTrue);
        expect(calledWithNull, isTrue);
        expect(firestoreConfigured, isTrue);
      },
    );

    test('returns false without configuring Firestore when init fails', () async {
      var firestoreConfigured = false;

      final result = await FirebaseConfiguration.initializeWith(
        configuredOptions: null,
        isInitializedCheck: () => false,
        initializeApp: (_) async => throw StateError('no native config'),
        configureFirestore: () => firestoreConfigured = true,
      );

      expect(result, isFalse);
      expect(firestoreConfigured, isFalse);
    });

    test(
      'skips initializeApp when already initialized and still configures Firestore',
      () async {
        var initCalls = 0;
        var firestoreConfigured = false;

        final result = await FirebaseConfiguration.initializeWith(
          configuredOptions: null,
          isInitializedCheck: () => true,
          initializeApp: (_) async {
            initCalls += 1;
            return null;
          },
          configureFirestore: () => firestoreConfigured = true,
        );

        expect(result, isTrue);
        expect(initCalls, 0);
        expect(firestoreConfigured, isTrue);
      },
    );
  });

  group('FirebaseAppConfiguration facade', () {
    test('mirrors FirebaseConfiguration defaults and throws when unconfigured', () async {
      expect(FirebaseAppConfiguration.options, FirebaseConfiguration.options);
      expect(
        FirebaseAppConfiguration.isConfigured,
        FirebaseConfiguration.isConfigured,
      );
      await expectLater(
        FirebaseAppConfiguration.ensureInitialized(),
        throwsA(isA<FirebaseAppConfigurationException>()),
      );
    });
  });
}
