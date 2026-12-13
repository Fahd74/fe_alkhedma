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
  })  : authInterceptor = authInterceptor ?? const AuthTokenInterceptor(),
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
      queryParameters: {
        ...uri.queryParameters,
        ...filteredQuery,
      },
    );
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

    int attempt = 0;
    while (true) {
      try {
        final headers = <String, String>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          ...options.headers,
        };

        if (stableIdempotencyKey != null && stableIdempotencyKey.isNotEmpty) {
          headers['Idempotency-Key'] = stableIdempotencyKey;
        }

        if (options.expectedVersion != null) {
          headers['X-Expected-Version'] = options.expectedVersion.toString();
        }

        final authedHeaders = await authInterceptor.attachAuthHeader(
          headers: headers,
          requiresAuth: options.requiresAuth,
        );

        final response = await _executeRequest(
          method,
          uri,
          authedHeaders,
          body,
        ).timeout(timeoutDuration);

        final rawBody = await utf8.decodeStream(response);
        final statusCode = response.statusCode;

        if (statusCode >= 200 && statusCode < 300) {
          if (rawBody.trim().isEmpty) return null;
          return jsonDecode(rawBody);
        }

        throw _mapHttpError(statusCode, rawBody);
      } on TimeoutException {
        if (attempt < options.maxRetries) {
          attempt++;
          continue;
        }
        throw const ApiException(
          message: 'انتهت مهلة الاتصال بالخادم',
          code: 'TIMEOUT',
          isTimeout: true,
        );
      } on SocketException {
        if (attempt < options.maxRetries) {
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
        throw ApiException(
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
        request.write(encoded);
      }

      return await request.close();
    } finally {
      client.close(force: false);
    }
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

    final message = decoded?['message'] as String? ??
        decoded?['error'] as String? ??
        _defaultMessageForStatus(statusCode);
    final code = decoded?['code'] as String?;
    final fieldErrors = decoded?['errors'] is Map<String, dynamic>
        ? decoded!['errors'] as Map<String, dynamic>
        : decoded?['field_errors'] is Map<String, dynamic>
            ? decoded!['field_errors'] as Map<String, dynamic>
            : null;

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
}
