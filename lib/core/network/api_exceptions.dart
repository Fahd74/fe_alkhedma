class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, dynamic>? fieldErrors;
  final Map<String, dynamic>? details;
  final int? retryAfterSeconds;
  final bool isTimeout;
  final bool isNetworkError;

  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.fieldErrors,
    this.details,
    this.retryAfterSeconds,
    this.isTimeout = false,
    this.isNetworkError = false,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isRateLimited => statusCode == 429 || code == 'RATE_LIMITED';
  bool get isValidationError =>
      statusCode == 400 || statusCode == 422 || (fieldErrors != null && fieldErrors!.isNotEmpty);

  int? get expectedVersion => details?['expectedVersion'] as int?;
  int? get currentVersion => details?['currentVersion'] as int?;

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, code: $code, message: $message)';
}
