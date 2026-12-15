import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/notifications/data/device_registration_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeviceRegistrationRepository', () {
    late _FakeRemoteDataSource remote;
    late DeviceRegistrationRepository repository;

    setUp(() {
      remote = _FakeRemoteDataSource();
      repository = DeviceRegistrationRepository(remote);
    });

    test(
      'registers the installation using the authenticated API contract',
      () async {
        final status = await repository.register(
          deviceId: 'installation-123',
          fcmToken: 'fcm-token-value',
        );

        expect(status.deviceId, 'installation-123');
        expect(status.active, isTrue);
        expect(remote.registerPath, '/api/v1/devices/installation-123');
        expect(remote.registerBody, {'fcmToken': 'fcm-token-value'});
        expect(remote.registerOptions?.requiresAuth, isTrue);
      },
    );

    test('deactivates only the supplied installation on logout', () async {
      final status = await repository.deactivate(deviceId: 'installation-123');

      expect(status.deviceId, 'installation-123');
      expect(status.active, isFalse);
      expect(remote.deactivatePath, '/api/v1/devices/installation-123');
      expect(remote.deactivateOptions?.requiresAuth, isTrue);
    });

    test(
      'rejects an empty device id or token before making a request',
      () async {
        expect(
          () => repository.register(deviceId: ' ', fcmToken: 'token'),
          throwsFormatException,
        );
        expect(
          () => repository.register(deviceId: 'device', fcmToken: ' '),
          throwsFormatException,
        );
        expect(
          () => repository.deactivate(deviceId: ''),
          throwsFormatException,
        );
        expect(remote.registerPath, isNull);
        expect(remote.deactivatePath, isNull);
      },
    );

    test('encodes the installation id as one path segment', () async {
      await repository.deactivate(deviceId: 'install/one');

      expect(remote.deactivatePath, '/api/v1/devices/install%2Fone');
    });
  });
}

class _FakeRemoteDataSource implements DeviceRegistrationRemoteDataSource {
  String? registerPath;
  Map<String, Object?>? registerBody;
  RequestOptions? registerOptions;
  String? deactivatePath;
  RequestOptions? deactivateOptions;

  @override
  Future<Map<String, dynamic>> register(
    String path,
    Map<String, Object?> body, {
    required RequestOptions options,
  }) async {
    registerPath = path;
    registerBody = body;
    registerOptions = options;
    return {'deviceId': 'installation-123', 'active': true};
  }

  @override
  Future<Map<String, dynamic>> deactivate(
    String path, {
    required RequestOptions options,
  }) async {
    deactivatePath = path;
    deactivateOptions = options;
    return {'deviceId': 'installation-123', 'active': false};
  }
}
