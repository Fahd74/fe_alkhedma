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

        throw _mapHttpError(statusCode, rawBody);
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

  Future<({int statusCode, String body})> _executeRequestAndReadBody(
    String method,
    Uri uri,
    Map<String, String> headers,
    Object? body,
  ) async {
    final response = await _executeRequest(method, uri, headers, body);
    return (
      statusCode: response.statusCode,
      body: await utf8.decodeStream(response),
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

  ApiException _mapHttpError(int statusCode, String rawBody) {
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
    final details = errorDetails is Map ? errorDetails : null;
    final rawFieldErrors =
        details?['fieldErrors'] ??
        decoded?['errors'] ??
        decoded?['field_errors'];
    final fieldErrors = rawFieldErrors is Map
        ? Map<String, dynamic>.from(rawFieldErrors)
        : null;
    final message = error is Map
        ? _stringValue(error['message']) ?? _defaultMessageForStatus(statusCode)
        : _stringValue(decoded?['message']) ??
              (error is String ? error : null) ??
              _defaultMessageForStatus(statusCode);
    final code = error is Map
        ? _stringValue(error['code'])
        : _stringValue(decoded?['code']);

    return ApiException(
      message: message,
      statusCode: statusCode,
      code: code,
      fieldErrors: fieldErrors,
    );
  }

  String _defaultMessageForStatus(int statusCode) {
    switch (statusCode) {
      case 401:
        return 'يلزم تسجيل الدخول أو تجديد الجلسة';
      case 403:
        return 'غير مسموح لك بتنفيذ هذا الإجراء';
      case 404:
        return 'العنصر المطلوب غير موجود';
      case 409:
        return 'حدث تعارض في بيانات الطلب';
      case 400:
      case 422:
        return 'البيانات المدخلة غير صحيحة';
      default:
        return 'فشل تنفيذ الطلب (رمز الحالة: $statusCode)';
    }
  }

  String? _stringValue(Object? value) => value is String ? value : null;
}
