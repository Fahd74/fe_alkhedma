abstract interface class AuthNotificationLifecycle {
  Future<void> onLoginCompleted();

  Future<void> onLogoutCompleted();
}
