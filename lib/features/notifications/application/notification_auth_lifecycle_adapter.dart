import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/device_registration_repository.dart';
import 'notification_permission_login_adapter.dart';
import 'notification_registration_coordinator.dart';

/// Adapter for the Auth feature to call after a session becomes active or ends.
///
/// The Auth feature owns login/logout state. Notifications only owns the
/// device-registration side effect and does not create or restore sessions.
class NotificationAuthLifecycleAdapter {
  NotificationAuthLifecycleAdapter(
    this._coordinator, {
    NotificationRegistrationErrorHandler? onRegistrationError,
    NotificationPermissionLoginAdapter? permissionAdapter,
    ShowNotificationPermissionExplanation? showPermissionExplanation,
  }) : _onRegistrationError = onRegistrationError ?? _reportRegistrationError,
       _permissionAdapter = permissionAdapter,
       _showPermissionExplanation = showPermissionExplanation;

  final NotificationRegistrationCoordinator _coordinator;
  final NotificationRegistrationErrorHandler _onRegistrationError;
  final NotificationPermissionLoginAdapter? _permissionAdapter;
  final ShowNotificationPermissionExplanation? _showPermissionExplanation;
  StreamSubscription<String>? _tokenRefreshSubscription;
  Future<void> _registrationQueue = Future<void>.value();

  Future<DeviceRegistrationStatus?> onLoginCompleted() async {
    final permissionAdapter = _permissionAdapter;
    final showExplanation = _showPermissionExplanation;
    if (permissionAdapter != null && showExplanation != null) {
      try {
        await permissionAdapter.onLoginCompleted(
          showExplanation: showExplanation,
        );
      } catch (_, stackTrace) {
        _onRegistrationError(stackTrace);
      }
    }
    _tokenRefreshSubscription ??= _coordinator.onTokenRefresh.listen(
      _registerRefreshedToken,
      onError: (Object _, StackTrace stackTrace) =>
          _onRegistrationError(stackTrace),
    );
    try {
      return await _enqueue(_coordinator.registerAfterLogin);
    } catch (_, stackTrace) {
      _onRegistrationError(stackTrace);
      return null;
    }
  }

  Future<DeviceRegistrationStatus?> onLogoutCompleted() async {
    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
    await _registrationQueue;
    try {
      return await _coordinator.deactivateOnLogout();
    } catch (_, stackTrace) {
      _onRegistrationError(stackTrace);
      return null;
    }
  }

  void _registerRefreshedToken(String token) {
    if (token.trim().isEmpty) return;
    unawaited(_enqueue(() => _registerRefreshedTokenSafely(token)));
  }

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final result = _registrationQueue.then((_) => operation());
    _registrationQueue = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<void> _registerRefreshedTokenSafely(String token) async {
    try {
      await _coordinator.registerToken(token);
    } catch (_, stackTrace) {
      _onRegistrationError(stackTrace);
    }
  }

  static void _reportRegistrationError(StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: StateError('Notification device registration failed.'),
        stack: stackTrace,
        library: 'notification token registration',
      ),
    );
  }
}

typedef NotificationRegistrationErrorHandler =
    void Function(StackTrace stackTrace);
