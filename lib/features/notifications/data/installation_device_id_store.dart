import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

abstract interface class DeviceIdStore {
  Future<String?> read();
  Future<String> getOrCreate();
}

class LocalDeviceIdStore implements DeviceIdStore {
  LocalDeviceIdStore({
    SharedPreferences? preferences,
    String Function()? generateId,
  }) : _preferences = preferences,
       _generateId = generateId ?? _generateUuid;

  static const storageKey = 'notification_installation_device_id';

  SharedPreferences? _preferences;
  final String Function() _generateId;
  Future<String>? _creationInFlight;

  Future<SharedPreferences> get _prefs async =>
      _preferences ??= await SharedPreferences.getInstance();

  @override
  Future<String?> read() async {
    final value = (await _prefs).getString(storageKey)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  @override
  Future<String> getOrCreate() async {
    final pending = _creationInFlight;
    if (pending != null) return pending;

    final creation = _readOrCreate();
    _creationInFlight = creation;
    try {
      return await creation;
    } finally {
      if (identical(_creationInFlight, creation)) {
        _creationInFlight = null;
      }
    }
  }

  Future<String> _readOrCreate() async {
    final existing = await read();
    if (existing != null) return existing;

    final generated = _generateId().trim();
    if (generated.isEmpty) {
      throw StateError('تعذر إنشاء معرّف تثبيت الجهاز.');
    }
    final saved = await (await _prefs).setString(storageKey, generated);
    if (!saved) {
      throw StateError('تعذر حفظ معرّف تثبيت الجهاز.');
    }
    return generated;
  }

  static String _generateUuid() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
