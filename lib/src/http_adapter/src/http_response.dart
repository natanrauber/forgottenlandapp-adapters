import 'package:dio/dio.dart';

class MyHttpResponse {
  MyHttpResponse({
    this.response,
    this.statusCode,
    this.statusMessage,
    this.data,
    this.method,
    this.path,
  });

  MyHttpResponse.fromResponse(this.response, {String? method, String? path})
      : data = response?.data,
        statusCode = response?.statusCode,
        statusMessage = response?.statusMessage,
        method = method ?? response?.requestOptions.method,
        path = path ?? response?.requestOptions.path;

  /// Vendor-typed escape hatch. Prefer the plain fields below
  /// ([statusCode], [statusMessage], [data], [method], [path]); this and
  /// [requestOptions] are marked for removal once call sites move to
  /// them, so consumers no longer need to import dio.
  final Response<dynamic>? response;
  final int? statusCode;
  final String? statusMessage;
  dynamic data;

  /// HTTP method of the request (e.g. GET), when known. Plain field so
  /// consumers do not need Dio's RequestOptions to log or route on it.
  final String? method;

  /// Request path/URL as passed to the client, when known.
  final String? path;

  bool get success => <int>[200, 201, 202, 204].contains(statusCode);

  bool get error => !success;

  bool get hasData {
    if (data is Map<String, dynamic> || data is List<dynamic>) return true;
    return false;
  }

  Map<String, dynamic> get dataAsMap {
    if (data is Map<String, dynamic>) return data as Map<String, dynamic>;
    return <String, dynamic>{};
  }

  List<dynamic> get dataAsList {
    if (data is List<dynamic>) return data as List<dynamic>;
    return <dynamic>[];
  }

  RequestOptions? get requestOptions => response?.requestOptions;
}
