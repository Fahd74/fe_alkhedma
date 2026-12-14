import 'dart:math';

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
    final pagination = json['pagination'] is Map<String, dynamic>
        ? json['pagination'] as Map<String, dynamic>
        : json;
    final rawItems =
        json['data'] as List<dynamic>? ??
        json['items'] as List<dynamic>? ??
        const [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(fromItemJson)
        .toList();
    final cursor =
        pagination['nextCursor'] as String? ??
        pagination['next_cursor'] as String?;
    final hasMoreValue =
        pagination['hasMore'] as bool? ??
        pagination['has_more'] as bool? ??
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
