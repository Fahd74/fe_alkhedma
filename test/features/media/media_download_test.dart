import 'dart:convert';
import 'dart:io';

import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/network/auth_token_interceptor.dart';
import 'package:fe_alkhedma/features/media/data/media_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('requests a download URL with the authenticated caller', () async {
    String? authorization;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      authorization = request.headers.value(HttpHeaders.authorizationHeader);
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({
          'data': {
            'downloadUrl': 'https://storage.example/download/media-1',
            'expiresAt': '2026-12-18T10:00:00Z',
          },
        }));
      await request.response.close();
    });

    final client = ApiClient(
      baseUrl: 'http://${server.address.address}:${server.port}',
      authInterceptor: const AuthTokenInterceptor(
        tokenProvider: _tokenProvider,
      ),
    );
    final result = await MediaRepository(client).getDownloadUrl('media-1');

    await server.close(force: true);
    expect(result.downloadUrl.path, '/download/media-1');
    expect(authorization, 'Bearer test-token');
  });

  test('surfaces an unauthorized download response', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      request.response
        ..statusCode = HttpStatus.forbidden
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({
          'error': {
            'code': 'FORBIDDEN',
            'message': 'غير مسموح لك بالوصول إلى الصورة',
          },
        }));
      await request.response.close();
    });

    final client = ApiClient(
      baseUrl: 'http://${server.address.address}:${server.port}',
      authInterceptor: const AuthTokenInterceptor(
        tokenProvider: _tokenProvider,
      ),
    );

    await expectLater(
      MediaRepository(client).getDownloadUrl('media-1'),
      throwsA(isA<ApiException>()
          .having((error) => error.statusCode, 'statusCode', 403)
          .having((error) => error.code, 'code', 'FORBIDDEN')),
    );
    await server.close(force: true);
  });

  test('deletes an asset through the authorized cleanup endpoint', () async {
    String? method;
    String? path;
    String? authorization;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      method = request.method;
      path = request.uri.path;
      authorization = request.headers.value(HttpHeaders.authorizationHeader);
      request.response.statusCode = HttpStatus.noContent;
      await request.response.close();
    });

    final client = ApiClient(
      baseUrl: 'http://${server.address.address}:${server.port}',
      authInterceptor: const AuthTokenInterceptor(
        tokenProvider: _tokenProvider,
      ),
    );
    await MediaRepository(client).delete('media-1');

    await server.close(force: true);
    expect(method, 'DELETE');
    expect(path, '/api/v1/media/media-1');
    expect(authorization, 'Bearer test-token');
  });
}

Future<String?> _tokenProvider({bool forceRefresh = false}) async => 'test-token';
