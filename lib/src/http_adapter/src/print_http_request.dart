import 'package:forgottenlandapp_utils/utils.dart';

import '../../../adapters.dart';

void printRequest(MyHttpResponse response, {bool printResponseData = false}) {
  String method = '${response.requestOptions?.method}';
  String endpoint = _getRelativePath(response.requestOptions?.path);
  // Fall back to the response's own statusMessage: network-failure responses
  // are built without an underlying Dio response, so response.response is null.
  final String? message = response.statusMessage ?? response.response?.statusMessage;
  String statusMessage = (message == null || message.isEmpty) ? '' : ': $message';
  String statusCode = '${response.statusCode}';
  String request = '[$statusCode] $method on "$endpoint"$statusMessage';

  if (response.error) {
    customPrint(request, color: PrintColor.red);
    // Print the raw payload, not dataAsMap: list responses would otherwise
    // print as an empty map and the payload would be silently dropped.
    if (printResponseData) customPrint(response.data, type: PrintType.json, color: PrintColor.yellow);
    return;
  }

  if (response.success) {
    customPrint(request, color: PrintColor.green);
    if (printResponseData) customPrint(response.data, type: PrintType.json, color: PrintColor.yellow);
    return;
  }

  customPrint(request, color: PrintColor.yellow);
  if (printResponseData) customPrint(response.data, type: PrintType.json, color: PrintColor.yellow);
}

String _getRelativePath(String? path) {
  if (path == null) return 'null';
  final String a = path.split('://').last;
  final String b = a.split('/').first;
  if (b.length <= 9) return a;
  // Truncate only the leading host: replaceAll would also mangle every other
  // occurrence of the host text inside the path or query.
  return '${b.substring(0, 9)}...${a.substring(b.length)}';
}
