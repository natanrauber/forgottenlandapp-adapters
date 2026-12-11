import 'package:dio/dio.dart';

import '../../../../adapters.dart';

class MyDioClient implements IHttpClient {
  MyDioClient({BaseOptions? baseOptions, this.postRequestCallback, this.printResponseData = false}) {
    // Copy the options: Dio keeps the given BaseOptions instance, so handing
    // it the shared static (or a caller-passed instance reused by another
    // client) would let one client mutate every other client's options.
    _dio = Dio((baseOptions ?? defaultBaseOptions).copyWith());
  }

  late Dio _dio;
  final dynamic Function(MyHttpResponse response)? postRequestCallback;
  final bool printResponseData;

  /// Releases the underlying Dio client (open connections, timers).
  ///
  /// The client must not be used after [close] is called.
  void close() {
    _dio.close();
  }

  static BaseOptions defaultBaseOptions = BaseOptions(
    headers: <String, dynamic>{'Content-Type': 'application/json'},
    sendTimeout: Duration(seconds: 10),
    receiveTimeout: Duration(seconds: 10),
    connectTimeout: Duration(seconds: 10),
  );

  @override
  Future<MyHttpResponse> get(String path, {Map<String, dynamic>? headers}) async {
    return _request(() => _dio.get(path, options: Options(headers: headers)));
  }

  @override
  Future<MyHttpResponse> post(String path, dynamic data, {Map<String, dynamic>? headers}) async {
    return _request(() => _dio.post(path, options: Options(headers: headers), data: data));
  }

  Future<MyHttpResponse> _request(Future<Response<dynamic>> Function() request) async {
    MyHttpResponse response = MyHttpResponse();

    try {
      response = MyHttpResponse.fromResponse(await request.call());
    } on DioException catch (e) {
      // Dio wraps network-level failures (connection refused, timeout, DNS)
      // in a DioException with no response. Map those to a concrete 500 with
      // the exception message instead of a null statusCode/statusMessage;
      // the old SocketException branch below was unreachable for the same
      // reason and is removed.
      response = e.response != null
          ? MyHttpResponse.fromResponse(e.response)
          : MyHttpResponse(statusCode: 500, statusMessage: e.message ?? e.toString());
    } catch (e) {
      response = MyHttpResponse(statusCode: 500, statusMessage: e.toString());
    }

    printRequest(response, printResponseData: printResponseData);
    postRequestCallback?.call(response);
    return response;
  }
}
