import 'http_client_exception.dart';
import 'http_client_request.dart';

abstract class HttpClientInterceptor {
  Future<void> onRequest(HttpClientRequest request);
  Future<void> onError(HttpClientException exception);
}
