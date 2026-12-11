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

  test('prints the status code and message of a response without a Dio response', () {
    final String line = capturePrintedLine(() {
      printRequest(MyHttpResponse(statusCode: 500, statusMessage: 'Connection refused'));
    });

    expect(line, contains('[500]'));
    expect(line, contains(': Connection refused'));
    expect(line, isNot(contains('[null]')));
  });
}
