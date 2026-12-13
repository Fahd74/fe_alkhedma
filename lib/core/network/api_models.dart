class PaginatedResponse<T> {
  final List<T> items;
  final String? nextCursor;
  final bool hasMore;

  const PaginatedResponse({
    required this.items,
    this.nextCursor,
    required this.hasMore,
  });

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> itemJson) fromItemJson,
  ) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(fromItemJson)
        .toList();
    final cursor =
        json['next_cursor'] as String? ?? json['nextCursor'] as String?;
    final hasMoreValue = json['has_more'] as bool? ??
        json['hasMore'] as bool? ??
        (cursor != null && cursor.isNotEmpty);

    return PaginatedResponse<T>(
      items: items,
      nextCursor: cursor,
      hasMore: hasMoreValue,
    );
  }
}

class RequestOptions {
  final Map<String, String> headers;
  final Map<String, dynamic>? queryParameters;
  final bool requiresAuth;
  final String? idempotencyKey;
  final int? expectedVersion;
  final Duration? timeout;
  final int maxRetries;

  const RequestOptions({
    this.headers = const {},
    this.queryParameters,
    this.requiresAuth = true,
    this.idempotencyKey,
    this.expectedVersion,
    this.timeout,
    this.maxRetries = 0,
  });

  static String generateIdempotencyKey() {
    final now = DateTime.now().microsecondsSinceEpoch;
    return 'idem-$now';
  }
}
