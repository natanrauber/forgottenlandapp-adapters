import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:forgottenlandapp_adapters/adapters.dart';
import 'package:test/test.dart';

Future<void> _respondJson(
  HttpRequest request,
  int statusCode,
  Object body,
) async {
  request.response
    ..statusCode = statusCode
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(body));
  await request.response.close();
}

void main() {
  late HttpServer server;
  late MyDioClient client;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest request) async {
      final String path = request.uri.path;
      if (path == '/ok-map') {
        await _respondJson(
          request,
          HttpStatus.ok,
          <String, dynamic>{'hello': 'world'},
        );
      } else if (path == '/ok-list') {
        await _respondJson(
          request,
          HttpStatus.ok,
          <dynamic>[
            <String, dynamic>{'id': 1},
            <String, dynamic>{'id': 2},
          ],
        );
      } else if (path == '/not-found') {
        await _respondJson(
          request,
          HttpStatus.notFound,
          <String, dynamic>{'error': 'nope'},
        );
      } else if (path == '/server-error') {
        await _respondJson(
          request,
          HttpStatus.internalServerError,
          <String, dynamic>{'error': 'boom'},
        );
      } else if (path == '/echo' && request.method == 'POST') {
        final String body = await utf8.decoder.bind(request).join();
        await _respondJson(
          request,
          HttpStatus.created,
          jsonDecode(body) as Map<String, dynamic>,
        );
      } else {
        await _respondJson(
          request,
          HttpStatus.notFound,
          <String, dynamic>{'error': 'unknown route'},
        );
      }
    });
    client = MyDioClient(
      baseOptions: BaseOptions(
        baseUrl: 'http://127.0.0.1:${server.port}',
      ),
    );
  });

  tearDown(() async {
    client.close();
    await server.close(force: true);
  });

  test('maps a 200 map payload to a successful response', () async {
    final MyHttpResponse response = await client.get('/ok-map');

    expect(response.statusCode, 200);
    expect(response.success, isTrue);
    expect(response.error, isFalse);
    expect(response.hasData, isTrue);
    expect(response.dataAsMap, <String, dynamic>{'hello': 'world'});
  });

  test('maps a 200 list payload to dataAsList', () async {
    final MyHttpResponse response = await client.get('/ok-list');

    expect(response.statusCode, 200);
    expect(response.success, isTrue);
    expect(response.hasData, isTrue);
    expect(response.dataAsList, hasLength(2));
    expect(response.dataAsList[0], <String, dynamic>{'id': 1});
    expect(response.dataAsMap, isEmpty);
  });

  test('maps a 404 to an error response', () async {
    final MyHttpResponse response = await client.get('/not-found');

    expect(response.statusCode, 404);
    expect(response.success, isFalse);
    expect(response.error, isTrue);
    expect(response.dataAsMap, <String, dynamic>{'error': 'nope'});
  });

  test('maps a 500 to an error response', () async {
    final MyHttpResponse response = await client.get('/server-error');

    expect(response.statusCode, 500);
    expect(response.success, isFalse);
    expect(response.error, isTrue);
  });

  test('posts data and maps a 201 response', () async {
    final MyHttpResponse response = await client.post(
      '/echo',
      <String, dynamic>{'ping': 'pong'},
    );

    expect(response.statusCode, 201);
    expect(response.success, isTrue);
    expect(response.dataAsMap, <String, dynamic>{'ping': 'pong'});
  });

  test('reports a network failure without throwing', () async {
    final MyDioClient unreachable = MyDioClient(
      baseOptions: BaseOptions(baseUrl: 'http://127.0.0.1:1'),
    );
    addTearDown(unreachable.close);

    final MyHttpResponse response = await unreachable.get('/ok-map');

    expect(response.success, isFalse);
    expect(response.statusCode, isNull);
  });

  test('close releases the client without throwing', () {
    final MyDioClient fresh = MyDioClient();

    expect(fresh.close, returnsNormally);
  });

  test('close is reachable through the IHttpClient interface', () {
    final IHttpClient fresh = MyDioClient();

    expect(fresh.close, returnsNormally);
  });
  test('default-constructed clients do not share mutable BaseOptions', () async {
    final HttpServer ownServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final List<Map<String, String>> seenHeaders = <Map<String, String>>[];
    ownServer.listen((HttpRequest request) async {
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
    final String baseUrl = 'http://127.0.0.1:${ownServer.port}';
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
      await ownServer.close(force: true);
    }
  });
}
