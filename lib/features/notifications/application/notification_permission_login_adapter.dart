import 'fcm_poc_cubit.dart';

abstract interface class NotificationPermissionSession {
  Future<void> initialize();
  bool get shouldExplainPermission;
  Future<void> requestPermission();
}

class FcmPermissionSession implements NotificationPermissionSession {
  const FcmPermissionSession(this._cubit);

  final FcmPocCubit _cubit;

  @override
  Future<void> initialize() => _cubit.initialize();

  @override
  bool get shouldExplainPermission => _cubit.state.canRequestPermission;

  @override
  Future<void> requestPermission() => _cubit.requestPermission();
}

typedef ShowNotificationPermissionExplanation = Future<bool> Function();

class NotificationPermissionLoginAdapter {
  const NotificationPermissionLoginAdapter(this._session);

  final NotificationPermissionSession _session;

  Future<bool> onLoginCompleted({
    required ShowNotificationPermissionExplanation showExplanation,
  }) async {
    await _session.initialize();
    if (!_session.shouldExplainPermission) return false;
    if (!await showExplanation()) return false;
    await _session.requestPermission();
    return true;
  }
}
