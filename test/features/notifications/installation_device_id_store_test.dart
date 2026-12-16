import 'package:fe_alkhedma/features/notifications/data/installation_device_id_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'persists and reuses one generated UUID v4 for the installation',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final store = LocalDeviceIdStore(preferences: preferences);

      final installationId = await store.getOrCreate();
      final reloadedStore = LocalDeviceIdStore(
        preferences: preferences,
        generateId: () => throw StateError('A saved ID should be reused.'),
      );

      expect(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch(installationId),
        isTrue,
      );
      expect(
        preferences.getString(LocalDeviceIdStore.storageKey),
        installationId,
      );
      expect(await reloadedStore.getOrCreate(), installationId);
    },
  );

  test(
    'coalesces concurrent requests to one persisted installation ID',
    () async {
      final preferences = await SharedPreferences.getInstance();
      const installationId = '4fd84d0d-7421-4d68-8127-4498dd854d31';
      var generationCount = 0;
      final store = LocalDeviceIdStore(
        preferences: preferences,
        generateId: () {
          generationCount++;
          return installationId;
        },
      );

      final ids = await Future.wait([
        store.getOrCreate(),
        store.getOrCreate(),
        store.getOrCreate(),
      ]);

      expect(ids, everyElement(installationId));
      expect(generationCount, 1);
      expect(
        preferences.getString(LocalDeviceIdStore.storageKey),
        installationId,
      );
    },
  );
}
