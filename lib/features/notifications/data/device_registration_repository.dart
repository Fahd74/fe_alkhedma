import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';

abstract interface class DeviceRegistrationRemoteDataSource {
  Future<Map<String, dynamic>> register(
    String path,
    Map<String, Object?> body, {
    required RequestOptions options,
  });

  Future<Map<String, dynamic>> deactivate(
    String path, {
    required RequestOptions options,
  });
}

class ApiDeviceRegistrationRemoteDataSource
    implements DeviceRegistrationRemoteDataSource {
  const ApiDeviceRegistrationRemoteDataSource(this._client);

  final ApiClient _client;

  @override
  Future<Map<String, dynamic>> register(
    String path,
    Map<String, Object?> body, {
    required RequestOptions options,
  }) async =>
      _responseData(await _client.put(path, body: body, options: options));

  @override
  Future<Map<String, dynamic>> deactivate(
    String path, {
    required RequestOptions options,
  }) async => _responseData(await _client.delete(path, options: options));

  static Map<String, dynamic> _responseData(Object? response) {
    if (response is Map<String, dynamic> && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw const FormatException('استجابة تسجيل الجهاز غير متوافقة مع العقد.');
  }
}

class DeviceRegistrationStatus {
  const DeviceRegistrationStatus({
    required this.deviceId,
    required this.active,
  });

  final String deviceId;
  final bool active;

  factory DeviceRegistrationStatus.fromJson(Map<String, dynamic> json) {
    final deviceId = json['deviceId'];
    final active = json['active'];
    if (deviceId is! String || deviceId.trim().isEmpty || active is! bool) {
      throw const FormatException('حالة تسجيل الجهاز غير متوافقة مع العقد.');
    }
    return DeviceRegistrationStatus(deviceId: deviceId, active: active);
  }
}

class DeviceRegistrationRepository {
  const DeviceRegistrationRepository(this._remote);

  final DeviceRegistrationRemoteDataSource _remote;

  Future<DeviceRegistrationStatus> register({
    required String deviceId,
    required String fcmToken,
  }) async {
    _requireNonEmpty(deviceId, 'معرّف الجهاز');
    _requireNonEmpty(fcmToken, 'رمز الإشعارات');
    final path = _devicePath(deviceId);
    final response = await _remote.register(path, {
      'fcmToken': fcmToken,
    }, options: const RequestOptions(requiresAuth: true));
    return DeviceRegistrationStatus.fromJson(response);
  }

  Future<DeviceRegistrationStatus> deactivate({
    required String deviceId,
  }) async {
    _requireNonEmpty(deviceId, 'معرّف الجهاز');
    final response = await _remote.deactivate(
      _devicePath(deviceId),
      options: const RequestOptions(requiresAuth: true),
    );
    return DeviceRegistrationStatus.fromJson(response);
  }

  static String _devicePath(String deviceId) =>
      '/api/v1/devices/${Uri.encodeComponent(deviceId)}';

  static void _requireNonEmpty(String value, String label) {
    if (value.trim().isEmpty) {
      throw FormatException('$label مطلوب.');
    }
  }
}
