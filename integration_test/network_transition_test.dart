import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fe_alkhedma/core/storage/cache_refresh_coordinator.dart';
import 'package:fe_alkhedma/core/storage/cache_refresh_lifecycle.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Run explicitly on an emulator. Toggle its connection after the printed
// markers; restore the original network state after the test.
const _enabled = bool.fromEnvironment('RUN_NETWORK_TRANSITION');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'a real reconnect triggers a foreground cache refresh',
    (tester) async {
      final connectivity = Connectivity();
      final coordinator = _RecordingCoordinator();
      final initial = await connectivity.checkConnectivity();
      expect(initial.any((value) => value != ConnectivityResult.none), isTrue);

      await tester.pumpWidget(
        CacheRefreshLifecycle(
          coordinator: coordinator,
          connectivity: connectivity,
          child: const SizedBox.shrink(),
        ),
      );

      await tester.runAsync(() async {
        // Let the lifecycle finish its initial connectivity check first.
        await Future<void>.delayed(const Duration(seconds: 2));
        final disconnected = connectivity.onConnectivityChanged.firstWhere(
          (values) => values.every((value) => value == ConnectivityResult.none),
        );
        // The host uses these markers to toggle the emulator connection.
        // ignore: avoid_print
        print('NETWORK_READY_TO_DISCONNECT');
        await disconnected.timeout(const Duration(seconds: 90));
        // ignore: avoid_print
        print('NETWORK_READY_TO_RECONNECT');
        await coordinator.restored.future.timeout(const Duration(seconds: 90));
      });

      expect(coordinator.restored.isCompleted, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    skip: !_enabled,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}

class _RecordingCoordinator extends Fake implements CacheRefreshCoordinator {
  final restored = Completer<void>();

  @override
  Future<void> notifyTrigger(
    CacheRefreshTrigger trigger, {
    bool isAppForegrounded = true,
  }) async {
    if (trigger == CacheRefreshTrigger.connectivityRestored &&
        isAppForegrounded &&
        !restored.isCompleted) {
      restored.complete();
    }
  }
}
