class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, dynamic>? fieldErrors;
  final bool isTimeout;
  final bool isNetworkError;

  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.fieldErrors,
    this.isTimeout = false,
    this.isNetworkError = false,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isValidationError =>
      statusCode == 400 || statusCode == 422 || (fieldErrors != null && fieldErrors!.isNotEmpty);

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, code: $code, message: $message)';
}
