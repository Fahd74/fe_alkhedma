import 'dart:async';

import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_auth_lifecycle_adapter.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_registration_coordinator.dart';
import 'package:fe_alkhedma/features/notifications/data/device_registration_repository.dart';
import 'package:fe_alkhedma/features/notifications/data/installation_device_id_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registers the device when Auth reports completed login', () async {
    final remote = _FakeRemote();
    final adapter = NotificationAuthLifecycleAdapter(
      NotificationRegistrationCoordinator(
        deviceIdStore: _FakeStore(),
        repository: DeviceRegistrationRepository(remote),
        tokenSource: _FakeTokenSource('token-1'),
      ),
    );

    await adapter.onLoginCompleted();

    expect(remote.registered, ['install-1:token-1']);
  });

  test('deactivates the device when Auth reports completed logout', () async {
    final remote = _FakeRemote();
    final adapter = NotificationAuthLifecycleAdapter(
      NotificationRegistrationCoordinator(
        deviceIdStore: _FakeStore(),
        repository: DeviceRegistrationRepository(remote),
        tokenSource: _FakeTokenSource(null),
      ),
    );

    await adapter.onLogoutCompleted();

    expect(remote.deactivated, ['install-1']);
  });

  test('reports a token timeout without blocking the Auth lifecycle', () async {
    final errors = <StackTrace>[];
    final adapter = NotificationAuthLifecycleAdapter(
      NotificationRegistrationCoordinator(
        deviceIdStore: _FakeStore(),
        repository: DeviceRegistrationRepository(_FakeRemote()),
        tokenSource: _HangingTokenSource(),
        tokenFetchTimeout: const Duration(milliseconds: 10),
      ),
      onRegistrationError: errors.add,
    );

    final status = await adapter.onLoginCompleted();

    expect(status, isNull);
    expect(errors, hasLength(1));
    await adapter.onLogoutCompleted();
  });

  test(
    'registers refreshed FCM tokens against the same installation ID',
    () async {
      final remote = _FakeRemote();
      final tokenSource = _FakeTokenSource('fcm-token-1');
      addTearDown(tokenSource.dispose);
      final adapter = NotificationAuthLifecycleAdapter(
        NotificationRegistrationCoordinator(
          deviceIdStore: _FakeStore(),
          repository: DeviceRegistrationRepository(remote),
          tokenSource: tokenSource,
        ),
      );

      await adapter.onLoginCompleted();
      remote.registrationGate = Completer<void>();
      remote.registrationStarted = Completer<void>();
      tokenSource.refreshes.add('fcm-token-2');
      await remote.registrationStarted!.future;

      expect(remote.registered, [
        'install-1:fcm-token-1',
        'install-1:fcm-token-2',
      ]);

      final logout = adapter.onLogoutCompleted();
      await Future<void>.delayed(Duration.zero);
      expect(remote.deactivated, isEmpty);

      remote.registrationGate!.complete();
      await logout;
      expect(remote.deactivated, ['install-1']);

      tokenSource.refreshes.add('fcm-token-3');
      await Future<void>.delayed(Duration.zero);
      expect(remote.registered, hasLength(2));
    },
  );
}

class _FakeStore implements DeviceIdStore {
  @override
  Future<String?> read() async => 'install-1';

  @override
  Future<String> getOrCreate() async => 'install-1';
}

class _FakeTokenSource implements FcmTokenSource {
  _FakeTokenSource(this.token);
  final String? token;
  final StreamController<String> refreshes =
      StreamController<String>.broadcast();

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => refreshes.stream;

  Future<void> dispose() => refreshes.close();
}

class _HangingTokenSource implements FcmTokenSource {
  @override
  Future<String?> getToken() => Completer<String?>().future;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}

class _FakeRemote implements DeviceRegistrationRemoteDataSource {
  final registered = <String>[];
  final deactivated = <String>[];
  Completer<void>? registrationGate;
  Completer<void>? registrationStarted;

  @override
  Future<Map<String, dynamic>> register(
    String path,
    Map<String, Object?> body, {
    required RequestOptions options,
  }) async {
    registered.add('${path.split('/').last}:${body['fcmToken']}');
    final gate = registrationGate;
    if (gate != null) {
      registrationStarted?.complete();
      await gate.future;
    }
    return const {'deviceId': 'install-1', 'active': true};
  }

  @override
  Future<Map<String, dynamic>> deactivate(
    String path, {
    required RequestOptions options,
  }) async {
    deactivated.add(path.split('/').last);
    return const {'deviceId': 'install-1', 'active': false};
  }
}
