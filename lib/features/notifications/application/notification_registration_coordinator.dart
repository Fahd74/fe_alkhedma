import '../data/device_registration_repository.dart';
import '../data/installation_device_id_store.dart';

abstract interface class FcmTokenSource {
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
}

class NotificationRegistrationCoordinator {
  const NotificationRegistrationCoordinator({
    required this._deviceIdStore,
    required this._repository,
    required this._tokenSource,
    this.tokenFetchTimeout = const Duration(seconds: 20),
  });

  final DeviceIdStore _deviceIdStore;
  final DeviceRegistrationRepository _repository;
  final FcmTokenSource _tokenSource;
  final Duration tokenFetchTimeout;

  Stream<String> get onTokenRefresh => _tokenSource.onTokenRefresh;

  Future<DeviceRegistrationStatus?> registerAfterLogin() async {
    final token = await _tokenSource.getToken().timeout(tokenFetchTimeout);
    if (token == null || token.trim().isEmpty) return null;
    return registerToken(token);
  }

  Future<DeviceRegistrationStatus> registerToken(String token) async {
    final deviceId = await _deviceIdStore.getOrCreate();
    return _repository.register(deviceId: deviceId, fcmToken: token);
  }

  Future<DeviceRegistrationStatus?> deactivateOnLogout() async {
    final deviceId = await _deviceIdStore.read();
    if (deviceId == null) return null;
    return _repository.deactivate(deviceId: deviceId);
  }
}
