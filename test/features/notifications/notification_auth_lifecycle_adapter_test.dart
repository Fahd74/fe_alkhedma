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
}

class _FakeRemote implements DeviceRegistrationRemoteDataSource {
  final registered = <String>[];
  final deactivated = <String>[];

  @override
  Future<Map<String, dynamic>> register(
    String path,
    Map<String, Object?> body, {
    required RequestOptions options,
  }) async {
    registered.add('${path.split('/').last}:${body['fcmToken']}');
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
