import 'dart:async';

import 'package:dio/dio.dart';
import 'package:forgottenlandapp_adapters/adapters.dart';
import 'package:test/test.dart';

String capturePrintedLine(void Function() run) {
  final List<String> printed = <String>[];
  runZoned<void>(run,
      zoneSpecification: ZoneSpecification(print: (Zone self, ZoneDelegate parent, Zone zone, String line) {
    printed.add(line);
  }));
  expect(printed, hasLength(1));
  return printed.single;
}

void main() {
  test('_getRelativePath truncates only the leading host', () {
    final String line = capturePrintedLine(() {
      final Response<dynamic> raw = Response<dynamic>(
        requestOptions: RequestOptions(
          path: 'https://api.example.com/api.example.com/things',
        ),
        statusCode: 200,
        statusMessage: 'OK',
      );
      printRequest(MyHttpResponse.fromResponse(raw));
    });

    expect(line, contains('api.examp.../api.example.com/things'));
    expect(line, isNot(contains('api.examp.../api.examp...')));
  });

  test('_getRelativePath leaves short hosts and paths without the host intact', () {
    final String shortHost = capturePrintedLine(() {
      final Response<dynamic> raw = Response<dynamic>(
        requestOptions: RequestOptions(path: 'https://api.io/items'),
        statusCode: 200,
        statusMessage: 'OK',
      );
      printRequest(MyHttpResponse.fromResponse(raw));
    });
    expect(shortHost, contains('api.io/items'));

    final String longHost = capturePrintedLine(() {
      final Response<dynamic> raw = Response<dynamic>(
        requestOptions: RequestOptions(path: 'https://verylonghostname.example.com/api/things'),
        statusCode: 200,
        statusMessage: 'OK',
      );
      printRequest(MyHttpResponse.fromResponse(raw));
    });
    expect(longHost, contains('verylongh.../api/things'));
  });

  test('MyHttpResponse exposes plain method/path without RequestOptions', () {
    final Response<dynamic> raw = Response<dynamic>(
      requestOptions: RequestOptions(path: 'https://api.example.com/things', method: 'POST'),
      statusCode: 201,
      statusMessage: 'Created',
    );
    final MyHttpResponse response = MyHttpResponse.fromResponse(raw);
    expect(response.method, 'POST');
    expect(response.path, 'https://api.example.com/things');

    // Network-failure shape: no Dio response, method/path passed through.
    final MyHttpResponse failed = MyHttpResponse.fromResponse(null, method: 'GET', path: '/things');
    expect(failed.method, 'GET');
    expect(failed.path, '/things');
    expect(failed.statusCode, isNull);
  });
}
