import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_exceptions.dart';
import 'api_models.dart';
import 'auth_token_interceptor.dart';

typedef HttpRequestExecutor = Future<HttpClientResponse> Function(
  String method,
  Uri uri,
  Map<String, String> headers,
  Object? body,
);

class ApiClient {
  final String baseUrl;
  final AuthTokenInterceptor authInterceptor;
  final Duration defaultTimeout;
  final HttpRequestExecutor? _executor;

  ApiClient({
    required this.baseUrl,
    AuthTokenInterceptor? authInterceptor,
    this.defaultTimeout = const Duration(seconds: 20),
    HttpRequestExecutor? executor,
  }) : authInterceptor = authInterceptor ?? const AuthTokenInterceptor(),
       _executor = executor;

  Future<dynamic> get(
    String path, {
    RequestOptions options = const RequestOptions(),
  }) {
    return _send('GET', path, options: options);
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    RequestOptions options = const RequestOptions(),
  }) {
    return _send('POST', path, body: body, options: options);
  }

  Future<dynamic> put(
    String path, {
    Object? body,
    RequestOptions options = const RequestOptions(),
  }) {
    return _send('PUT', path, body: body, options: options);
  }

  Future<dynamic> patch(
    String path, {
    Object? body,
    RequestOptions options = const RequestOptions(),
  }) {
    return _send('PATCH', path, body: body, options: options);
  }

  Future<dynamic> delete(
    String path, {
    Object? body,
    RequestOptions options = const RequestOptions(),
  }) {
    return _send('DELETE', path, body: body, options: options);
  }

  Uri _buildUri(String path, Map<String, dynamic>? queryParameters) {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$normalizedBase$normalizedPath');

    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }

    final filteredQuery = <String, String>{};
    queryParameters.forEach((key, value) {
      if (value != null) {
        filteredQuery[key] = value.toString();
      }
    });

    return uri.replace(
      queryParameters: {...uri.queryParameters, ...filteredQuery},
    );
  }

  Future<dynamic> _resolveHeaders({
    required Map<String, String> baseHeaders,
    required String? idempotencyKey,
    required bool requiresAuth,
    required bool forceRefresh,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...baseHeaders,
    };

    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey;
    }

    final Map<String, String> authedHeaders;
    try {
      authedHeaders = await authInterceptor.attachAuthHeader(
        headers: headers,
        requiresAuth: requiresAuth,
        forceRefresh: forceRefresh,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        message: 'تعذر التحقق من رمز المصادقة أو تجديد الجلسة',
        statusCode: 401,
        code: 'TOKEN_ERROR',
      );
    }

    if (requiresAuth && !authedHeaders.containsKey('Authorization')) {
      throw const ApiException(
        message: 'يلزم تسجيل الدخول أو تجديد الجلسة',
        statusCode: 401,
        code: 'UNAUTHENTICATED',
      );
    }

    return authedHeaders;
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    required RequestOptions options,
  }) async {
    final uri = _buildUri(path, options.queryParameters);
    final stableIdempotencyKey = options.idempotencyKey;
    final timeoutDuration = options.timeout ?? defaultTimeout;
    final requestBody = _bodyWithExpectedVersion(body, options.expectedVersion);

    int attempt = 0;
    bool refreshedAfter401 = false;
    bool forceRefreshNextToken = false;

    while (true) {
      try {
        final authedHeaders = await _resolveHeaders(
          baseHeaders: options.headers,
          idempotencyKey: stableIdempotencyKey,
          requiresAuth: options.requiresAuth,
          forceRefresh: forceRefreshNextToken,
        ).timeout(timeoutDuration);
        forceRefreshNextToken = false;

        final response = await _executeRequestAndReadBody(
          method,
          uri,
          authedHeaders,
          requestBody,
        ).timeout(timeoutDuration);

        final statusCode = response.statusCode;
        final rawBody = response.body;

        if (statusCode >= 200 && statusCode < 300) {
          if (rawBody.trim().isEmpty) return null;
          return jsonDecode(rawBody);
        }

        final canSafelyRetryAfter401 =
            method == 'GET' ||
            (stableIdempotencyKey != null &&
                stableIdempotencyKey.trim().isNotEmpty);
        if (statusCode == 401 &&
            options.requiresAuth &&
            canSafelyRetryAfter401 &&
            !refreshedAfter401) {
          refreshedAfter401 = true;
          forceRefreshNextToken = true;
          continue;
        }

        throw _mapHttpError(statusCode, rawBody, retryAfterHeader: response.retryAfter);
      } on TimeoutException {
        if (method == 'GET' && attempt < options.maxRetries) {
          attempt++;
          continue;
        }
        throw const ApiException(
          message: 'انتهت مهلة الاتصال بالخادم',
          code: 'TIMEOUT',
          isTimeout: true,
        );
      } on SocketException {
        if (method == 'GET' && attempt < options.maxRetries) {
          attempt++;
          continue;
        }
        throw const ApiException(
          message: 'تعذر الاتصال بالشبكة',
          code: 'NETWORK_ERROR',
          isNetworkError: true,
        );
      } on ApiException {
        rethrow;
      } catch (e) {
        throw const ApiException(
          message: 'حدث خطأ غير متوقع أثناء الاتصال بالخادم',
          code: 'UNKNOWN_ERROR',
        );
      }
    }
  }

  Future<HttpClientResponse> _executeRequest(
    String method,
    Uri uri,
    Map<String, String> headers,
    Object? body,
  ) async {
    if (_executor != null) {
      return _executor(method, uri, headers, body);
    }

    final client = HttpClient();
    try {
      final request = await client.openUrl(method, uri);
      headers.forEach((key, value) {
        request.headers.set(key, value);
      });

      if (body != null) {
        final encoded = body is String ? body : jsonEncode(body);
        request.add(utf8.encode(encoded));
      }

      return await request.close();
    } finally {
      client.close(force: false);
    }
  }

  Future<({int statusCode, String body, String? retryAfter})> _executeRequestAndReadBody(
    String method,
    Uri uri,
    Map<String, String> headers,
    Object? body,
  ) async {
    final response = await _executeRequest(method, uri, headers, body);
    final statusCode = response.statusCode;
    final responseBody = await utf8.decodeStream(response);
    return (
      statusCode: statusCode,
      body: responseBody,
      retryAfter: statusCode == HttpStatus.tooManyRequests
          ? response.headers.value(HttpHeaders.retryAfterHeader)
          : null,
    );
  }

  Object? _bodyWithExpectedVersion(Object? body, int? expectedVersion) {
    if (expectedVersion == null) return body;
    if (body == null) return {'expectedVersion': expectedVersion};
    if (body is Map) {
      return {
        for (final entry in body.entries) entry.key.toString(): entry.value,
        'expectedVersion': expectedVersion,
      };
    }
    throw const ApiException(
      message: 'بيانات الطلب غير صالحة',
      code: 'INVALID_REQUEST',
    );
  }

  ApiException _mapHttpError(
    int statusCode,
    String rawBody, {
    String? retryAfterHeader,
  }) {
    Map<String, dynamic>? decoded;
    if (rawBody.trim().isNotEmpty) {
      try {
        final parsed = jsonDecode(rawBody);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      } catch (_) {}
    }

    final error = decoded?['error'];
    final errorDetails = error is Map ? error['details'] : null;
    final details = errorDetails is Map
        ? Map<String, dynamic>.from(errorDetails)
        : null;
    final rawFieldErrors =
        details?['fieldErrors'] ??
        decoded?['errors'] ??
        decoded?['field_errors'];
    final fieldErrors = rawFieldErrors is Map
        ? Map<String, dynamic>.from(rawFieldErrors)
        : null;
    final code = error is Map
        ? _stringValue(error['code'])
        : _stringValue(decoded?['code']);
    final rawMessage = error is Map
        ? _stringValue(error['message'])
        : _stringValue(decoded?['message']) ?? (error is String ? error : null);
    final retryAfterSeconds =
        _parseRetryAfter(retryAfterHeader) ??
        _intValue(details?['retryAfterSeconds']);
    final message = _resolveArabicMessage(
      statusCode: statusCode,
      code: code,
      rawMessage: rawMessage,
      retryAfterSeconds: retryAfterSeconds,
    );

    return ApiException(
      message: message,
      statusCode: statusCode,
      code: code,
      fieldErrors: fieldErrors,
      details: details,
      retryAfterSeconds: retryAfterSeconds,
    );
  }

  String _resolveArabicMessage({
    required int statusCode,
    required String? code,
    required String? rawMessage,
    required int? retryAfterSeconds,
  }) {
    if (rawMessage != null && _containsArabic(rawMessage)) {
      return rawMessage;
    }
    if (code != null) {
      final mapped = _messageForCode(code, retryAfterSeconds: retryAfterSeconds);
      if (mapped != null) return mapped;
    }
    return _defaultMessageForStatus(
      statusCode,
      retryAfterSeconds: retryAfterSeconds,
    );
  }

  String? _messageForCode(String code, {int? retryAfterSeconds}) {
    switch (code.toUpperCase()) {
      case 'UNAUTHENTICATED':
        return 'يلزم تسجيل الدخول أو تجديد الجلسة';
      case 'FORBIDDEN':
        return 'غير مسموح لك بتنفيذ هذا الإجراء';
      case 'NOT_FOUND':
        return 'العنصر المطلوب غير موجود';
      case 'VERSION_CONFLICT':
        return 'تم تحديث البيانات من طرف آخر، يرجى مراجعة أحدث نسخة';
      case 'STATE_CONFLICT':
        return 'الحالة الحالية لا تسمح بتنفيذ هذا الإجراء';
      case 'IDEMPOTENCY_KEY_REUSED':
        return 'تم استخدام مفتاح الطلب مسبقًا لبيانات مختلفة';
      case 'IDEMPOTENCY_IN_PROGRESS':
        return 'الطلب قيد التنفيذ حاليًا، يرجى الانتظار قليلًا';
      case 'RATE_LIMITED':
        return retryAfterSeconds != null
            ? 'تم تجاوز الحد المسموح للطلبات، يرجى المحاولة بعد $retryAfterSeconds ثانية'
            : 'تم تجاوز الحد المسموح للطلبات، يرجى الانتظار ثم المحاولة مرة أخرى';
      case 'INVALID_REQUEST':
      case 'VALIDATION_ERROR':
        return 'البيانات المدخلة غير صحيحة';
      case 'SERVICE_UNAVAILABLE':
        return 'الخدمة غير متاحة مؤقتًا، حاول مرة أخرى لاحقًا';
      case 'INTERNAL_ERROR':
        return 'حدث خطأ داخلي في الخادم، حاول مرة أخرى لاحقًا';
      default:
        return null;
    }
  }

  String _defaultMessageForStatus(int statusCode, {int? retryAfterSeconds}) {
    switch (statusCode) {
      case 401:
        return 'يلزم تسجيل الدخول أو تجديد الجلسة';
      case 403:
        return 'غير مسموح لك بتنفيذ هذا الإجراء';
      case 404:
        return 'العنصر المطلوب غير موجود';
      case 409:
        return 'حدث تعارض في بيانات الطلب';
      case 429:
        return retryAfterSeconds != null
            ? 'تم تجاوز الحد المسموح للطلبات، يرجى المحاولة بعد $retryAfterSeconds ثانية'
            : 'تم تجاوز الحد المسموح للطلبات، يرجى الانتظار ثم المحاولة مرة أخرى';
      case 400:
      case 422:
        return 'البيانات المدخلة غير صحيحة';
      case 503:
        return 'الخدمة غير متاحة مؤقتًا، حاول مرة أخرى لاحقًا';
      default:
        return 'فشل تنفيذ الطلب (رمز الحالة: $statusCode)';
    }
  }

  bool _containsArabic(String text) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(text);

  int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  int? _parseRetryAfter(String? header) {
    if (header == null || header.trim().isEmpty) return null;
    final seconds = int.tryParse(header.trim());
    if (seconds != null && seconds >= 0) return seconds;
    return null;
  }

  String? _stringValue(Object? value) => value is String ? value : null;
}
