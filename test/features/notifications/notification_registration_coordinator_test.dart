import 'dart:async';

import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_registration_coordinator.dart';
import 'package:fe_alkhedma/features/notifications/data/device_registration_repository.dart';
import 'package:fe_alkhedma/features/notifications/data/installation_device_id_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registers after login with a stable device id', () async {
    final remote = _FakeRemote();
    final coordinator = NotificationRegistrationCoordinator(
      deviceIdStore: _FakeStore(),
      repository: DeviceRegistrationRepository(remote),
      tokenSource: _FakeTokenSource('token-1'),
    );

    await coordinator.registerAfterLogin();

    expect(remote.registeredDeviceIds, ['install-1']);
    expect(remote.registeredTokens, ['token-1']);
  });

  test('stops waiting when FCM token retrieval exceeds its timeout', () async {
    final coordinator = NotificationRegistrationCoordinator(
      deviceIdStore: _FakeStore(),
      repository: DeviceRegistrationRepository(_FakeRemote()),
      tokenSource: _HangingTokenSource(),
      tokenFetchTimeout: const Duration(milliseconds: 10),
    );

    await expectLater(
      coordinator.registerAfterLogin(),
      throwsA(isA<TimeoutException>()),
    );
  });

  test('refreshes FCM token without changing the device id', () async {
    final remote = _FakeRemote();
    final coordinator = NotificationRegistrationCoordinator(
      deviceIdStore: _FakeStore(),
      repository: DeviceRegistrationRepository(remote),
      tokenSource: _FakeTokenSource(null),
    );

    await coordinator.registerToken('token-2');

    expect(remote.registeredDeviceIds, ['install-1']);
    expect(remote.registeredTokens, ['token-2']);
  });

  test('deactivates the stored device on logout', () async {
    final remote = _FakeRemote();
    final coordinator = NotificationRegistrationCoordinator(
      deviceIdStore: _FakeStore(),
      repository: DeviceRegistrationRepository(remote),
      tokenSource: _FakeTokenSource(null),
    );

    await coordinator.deactivateOnLogout();

    expect(remote.deactivatedDeviceIds, ['install-1']);
  });
}

class _FakeStore implements DeviceIdStore {
  @override
  Future<String?> read() async => 'install-1';

  @override
  Future<String> getOrCreate() async => 'install-1';
}

class _FakeTokenSource implements FcmTokenSource {
  const _FakeTokenSource(this.token);
  final String? token;

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}

class _HangingTokenSource implements FcmTokenSource {
  @override
  Future<String?> getToken() => Completer<String?>().future;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}

class _FakeRemote implements DeviceRegistrationRemoteDataSource {
  final registeredDeviceIds = <String>[];
  final registeredTokens = <String>[];
  final deactivatedDeviceIds = <String>[];

  @override
  Future<Map<String, dynamic>> register(
    String path,
    Map<String, Object?> body, {
    required RequestOptions options,
  }) async {
    registeredDeviceIds.add(path.split('/').last);
    registeredTokens.add(body['fcmToken']! as String);
    return const {'deviceId': 'install-1', 'active': true};
  }

  @override
  Future<Map<String, dynamic>> deactivate(
    String path, {
    required RequestOptions options,
  }) async {
    deactivatedDeviceIds.add(path.split('/').last);
    return const {'deviceId': 'install-1', 'active': false};
  }
}
