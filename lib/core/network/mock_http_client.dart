import 'http_client.dart';
import 'http_client_exception.dart';
import 'http_client_interceptor.dart';

class MockHttpClient implements HttpClient {
  @override
  Map<String, dynamic> headers = {};

  @override
  List<HttpClientInterceptor> interceptors = [];

  final Map<String, dynamic> _mockResponses = {};
  final Map<String, HttpClientException> _mockErrors = {};

  void mockResponse(String url, dynamic response) {
    _mockResponses[url] = response;
  }

  void mockError(String url, HttpClientException error) {
    _mockErrors[url] = error;
  }

  Future<dynamic> _handleMockRequest(String url) async {
    if (_mockErrors.containsKey(url)) {
      throw _mockErrors[url]!;
    }
    if (_mockResponses.containsKey(url)) {
      return _mockResponses[url];
    }
    throw HttpClientException(
      message: 'No mock response found for $url',
      statusCode: 404,
    );
  }

  @override
  Future<dynamic> get(
    String url, {
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) {
    return _handleMockRequest(url);
  }

  @override
  Future<dynamic> post(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) {
    return _handleMockRequest(url);
  }

  @override
  Future<dynamic> put(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) {
    return _handleMockRequest(url);
  }

  @override
  Future<dynamic> delete(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) {
    return _handleMockRequest(url);
  }

  @override
  void close() {}
}
