import 'dart:io';

import 'package:forgottenlandapp_adapters/adapters.dart';
import 'package:test/test.dart';

void main() {
  test('default-constructed clients do not share mutable BaseOptions', () async {
    final HttpServer server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final List<Map<String, String>> seenHeaders = <Map<String, String>>[];
    server.listen((HttpRequest request) async {
      final Map<String, String> headers = <String, String>{};
      request.headers.forEach((String name, List<String> values) {
        headers[name.toLowerCase()] = values.join(',');
      });
      seenHeaders.add(headers);
      request.response
        ..statusCode = HttpStatus.ok
        ..write('{}');
      await request.response.close();
    });
    final String baseUrl = 'http://127.0.0.1:${server.port}';
    try {
      final MyDioClient first = MyDioClient();
      // Mutate the shared static defaults AFTER the first client was built.
      MyDioClient.defaultBaseOptions.headers['X-Shared-Test'] = 'mutated';
      final MyDioClient second = MyDioClient();
      // Mutate again AFTER the second client was built.
      MyDioClient.defaultBaseOptions.headers['X-Shared-Test'] = 'mutated-again';

      await first.get('$baseUrl/first');
      await second.get('$baseUrl/second');

      expect(seenHeaders.length, 2);
      expect(
        seenHeaders[0]['x-shared-test'],
        isNull,
        reason: 'first client must not see mutations of the static defaults made after it was constructed',
      );
      expect(
        seenHeaders[1]['x-shared-test'],
        'mutated',
        reason: 'second client copies the defaults as they are at construction time',
      );
    } finally {
      MyDioClient.defaultBaseOptions.headers.remove('X-Shared-Test');
      await server.close(force: true);
    }
  });
}
