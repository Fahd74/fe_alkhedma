import '../data/device_registration_repository.dart';
import '../data/installation_device_id_store.dart';

abstract interface class FcmTokenSource {
  Future<String?> getToken();
}

class NotificationRegistrationCoordinator {
  const NotificationRegistrationCoordinator({
    required DeviceIdStore deviceIdStore,
    required DeviceRegistrationRepository repository,
    required FcmTokenSource tokenSource,
  }) : _deviceIdStore = deviceIdStore,
       _repository = repository,
       _tokenSource = tokenSource;

  final DeviceIdStore _deviceIdStore;
  final DeviceRegistrationRepository _repository;
  final FcmTokenSource _tokenSource;
  bool _authenticated = false;

  Future<DeviceRegistrationStatus?> registerAfterLogin() async {
    _authenticated = true;
    final token = await _tokenSource.getToken();
    if (token == null || token.trim().isEmpty) return null;
    return registerToken(token);
  }

  Future<DeviceRegistrationStatus> registerToken(String token) async {
    final deviceId = await _deviceIdStore.getOrCreate();
    return _repository.register(deviceId: deviceId, fcmToken: token);
  }

  Future<DeviceRegistrationStatus?> registerTokenIfAuthenticated(
    String token,
  ) async {
    if (!_authenticated) return null;
    return registerToken(token);
  }

  Future<DeviceRegistrationStatus?> deactivateOnLogout() async {
    _authenticated = false;
    final deviceId = await _deviceIdStore.read();
    if (deviceId == null) return null;
    return _repository.deactivate(deviceId: deviceId);
  }
}
