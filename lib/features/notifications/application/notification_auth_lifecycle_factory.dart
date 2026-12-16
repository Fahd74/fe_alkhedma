import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import 'firebase_fcm_token_source.dart';
import 'notification_auth_lifecycle_adapter.dart';
import 'notification_permission_login_adapter.dart';
import 'notification_registration_coordinator.dart';
import '../data/device_registration_repository.dart';
import '../data/installation_device_id_store.dart';

/// Composition root for the Auth feature's notification side effects.
///
/// Auth owns when to call [NotificationAuthLifecycleAdapter.onLoginCompleted]
/// and [NotificationAuthLifecycleAdapter.onLogoutCompleted]. This factory
/// owns constructing the shared API-backed notification dependencies.
class NotificationAuthLifecycleFactory {
  const NotificationAuthLifecycleFactory._();

  static NotificationAuthLifecycleAdapter create({
    required ApiClient apiClient,
    SharedPreferences? preferences,
    FirebaseMessagingTokenClient? messagingClient,
    DeviceIdStore? deviceIdStore,
    NotificationRegistrationErrorHandler? onRegistrationError,
    NotificationPermissionLoginAdapter? permissionAdapter,
    ShowNotificationPermissionExplanation? showPermissionExplanation,
  }) {
    final registrationRepository = DeviceRegistrationRepository(
      ApiDeviceRegistrationRemoteDataSource(apiClient),
    );
    final coordinator = NotificationRegistrationCoordinator(
      deviceIdStore: deviceIdStore ?? LocalDeviceIdStore(preferences: preferences),
      repository: registrationRepository,
      tokenSource: FirebaseFcmTokenSource(client: messagingClient),
    );
    return NotificationAuthLifecycleAdapter(
      coordinator,
      onRegistrationError: onRegistrationError,
      permissionAdapter: permissionAdapter,
      showPermissionExplanation: showPermissionExplanation,
    );
  }
}
