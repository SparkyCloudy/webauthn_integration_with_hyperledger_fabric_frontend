class HttpClientException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;
  final List<dynamic>? errors;

  HttpClientException({
    required this.message,
    this.statusCode,
    this.data,
    this.errors,
  });

  @override
  String toString() {
    return 'HttpClientException: $message (Status: $statusCode)';
  }
}
