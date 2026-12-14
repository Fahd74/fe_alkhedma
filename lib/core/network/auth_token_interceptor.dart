typedef TokenProvider = Future<String?> Function({bool forceRefresh});

class AuthTokenInterceptor {
  final TokenProvider? tokenProvider;

  const AuthTokenInterceptor({this.tokenProvider});

  Future<Map<String, String>> attachAuthHeader({
    required Map<String, String> headers,
    required bool requiresAuth,
    bool forceRefresh = false,
  }) async {
    final updated = Map<String, String>.from(headers);
    if (!requiresAuth) return updated;

    updated.removeWhere((key, _) => key.toLowerCase() == 'authorization');

    final token = await tokenProvider?.call(forceRefresh: forceRefresh);
    if (token != null && token.trim().isNotEmpty) {
      updated['Authorization'] = 'Bearer ${token.trim()}';
    }
    return updated;
  }
}
