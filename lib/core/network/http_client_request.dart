class HttpClientRequest {
  final String url;
  final String method;
  final Map<String, dynamic>? queryParameters;
  final Map<String, dynamic>? headers;
  final dynamic data;

  HttpClientRequest({
    required this.url,
    required this.method,
    this.queryParameters,
    this.headers,
    this.data,
  });
}
