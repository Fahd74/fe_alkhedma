import '../data/device_registration_repository.dart';
import 'notification_registration_coordinator.dart';

/// Adapter for the Auth feature to call after a session becomes active or ends.
///
/// The Auth feature owns login/logout state. Notifications only owns the
/// device-registration side effect and does not create or restore sessions.
class NotificationAuthLifecycleAdapter {
  const NotificationAuthLifecycleAdapter(this._coordinator);

  final NotificationRegistrationCoordinator _coordinator;

  Future<DeviceRegistrationStatus?> onLoginCompleted() =>
      _coordinator.registerAfterLogin();

  Future<DeviceRegistrationStatus?> onLogoutCompleted() =>
      _coordinator.deactivateOnLogout();
}
