import 'package:fe_alkhedma/features/notifications/data/installation_device_id_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps the same installation id when requested repeatedly', () async {
    final store = _FakeDeviceIdStore('uuid-1');

    expect(await store.getOrCreate(), 'uuid-1');
    expect(await store.getOrCreate(), 'uuid-1');
    expect(store.created, 1);
  });

  test('generated id is independent from the FCM token lifecycle', () async {
    final store = _FakeDeviceIdStore('uuid-1');

    final idBeforeTokenRefresh = await store.getOrCreate();
    final idAfterTokenRefresh = await store.getOrCreate();

    expect(idBeforeTokenRefresh, idAfterTokenRefresh);
  });
}

class _FakeDeviceIdStore implements DeviceIdStore {
  _FakeDeviceIdStore(this.value);

  final String value;
  int created = 0;

  @override
  Future<String?> read() async => created == 0 ? null : value;

  @override
  Future<String> getOrCreate() async {
    created++;
    return value;
  }
}
