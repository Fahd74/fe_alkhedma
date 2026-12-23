import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _origin = String.fromEnvironment('REGRESSION_API_ORIGIN');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android can reach the local Flask health endpoint', (
    tester,
  ) async {
    final origin = Uri.parse(_origin);
    expect(origin.scheme, 'http');
    expect(origin.host, anyOf('10.0.2.2', '127.0.0.1', 'localhost'));
    expect(origin.path, anyOf('', '/'));

    final result = await tester.runAsync(() async {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 15);
      try {
        final request = await client.getUrl(origin.resolve('/health'));
        final response = await request.close().timeout(
          const Duration(seconds: 15),
        );
        final body = await utf8.decoder.bind(response).join();
        return (response.statusCode, jsonDecode(body));
      } finally {
        client.close(force: true);
      }
    });

    expect(result?.$1, HttpStatus.ok);
    expect(result?.$2, isA<Map<String, dynamic>>());
    expect((result?.$2 as Map<String, dynamic>)['status'], 'ok');
  }, skip: _origin.isEmpty);
}
