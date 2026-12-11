import '../../../adapters.dart';

abstract class IHttpClient {
  Future<MyHttpResponse> get(String path, {Map<String, dynamic>? headers});
  Future<MyHttpResponse> post(String path, dynamic data, {Map<String, dynamic>? headers});

  /// Releases the underlying client (open connections, timers).
  ///
  /// The client must not be used after [close] is called.
  void close();
}
