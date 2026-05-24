import 'package:dio/browser.dart' show BrowserHttpClientAdapter;
import 'package:dio/dio.dart'
    show
        BaseOptions,
        Dio,
        DioException,
        ErrorInterceptorHandler,
        Options,
        QueuedInterceptorsWrapper,
        Response,
        ResponseType;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_dotenv/flutter_dotenv.dart' show dotenv;
import 'package:logger/logger.dart' show Logger;
import 'package:shared_preferences/shared_preferences.dart'
    show SharedPreferencesWithCache;
import 'package:siakad_web/core/network/http_client.dart' show HttpClient;
import 'package:siakad_web/core/network/http_client_exception.dart'
    show HttpClientException;
import 'package:siakad_web/core/network/http_client_interceptor.dart'
    show HttpClientInterceptor;
import 'package:siakad_web/core/network/http_client_request.dart'
    show HttpClientRequest;
import 'package:siakad_web/core/routes/app_router.dart' show appRouter;

class DioHttpClient implements HttpClient {
  final Logger _logger;
  final SharedPreferencesWithCache _prefs;
  late final Dio _dio;

  @override
  Map<String, dynamic> headers = {};

  @override
  List<HttpClientInterceptor> interceptors = [];

  DioHttpClient(this._logger, this._prefs) {
    _dio = _createClient();
  }

  Dio _createClient() {
    _logger.d('Initializing DioHttpClient');
    final dio = Dio(
      BaseOptions(
        baseUrl: dotenv.env['API_BASE_URL'] ?? 'http://localhost:8080',
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        responseType: ResponseType.json,
      ),
    );

    if (kIsWeb) {
      _logger.d('Setting up BrowserHttpClientAdapter with credentials for web');
      // Allow browser to manage cookies for cross-origin requests
      dio.httpClientAdapter = BrowserHttpClientAdapter(withCredentials: true);
    } else {
      _logger.d('Setting up mobile HTTP client adapter');
      // For mobile: Implement manual cookie/token handling here
    }

    dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onError: (DioException e, ErrorInterceptorHandler handler) async {
          if (e.response?.statusCode == 401) {
            final requestPath = e.requestOptions.path;

            // Prevent infinite loops if the refresh or login endpoints themselves return 401
            if (requestPath.contains('/auth/refresh') ||
                requestPath.contains('/auth/google')) {
              _logger.w(
                '401 on auth endpoint ($requestPath), failing through to avoid infinite loop.',
              );
              return handler.next(e);
            }

            _logger.i('401 Unauthorized detected. Attempting token refresh...');

            // Create a separate Dio instance to avoid triggering this same interceptor loop
            final refreshDio = Dio(
              BaseOptions(
                baseUrl: dio.options.baseUrl,
                connectTimeout: dio.options.connectTimeout,
                receiveTimeout: dio.options.receiveTimeout,
                responseType: ResponseType.json,
              ),
            );
            if (kIsWeb) {
              refreshDio.httpClientAdapter = BrowserHttpClientAdapter(
                withCredentials: true,
              );
            }

            try {
              // Call the refresh endpoint. It will use the HttpOnly cookie automatically.
              final refreshResponse = await refreshDio.post('/auth/refresh');

              _logger.d('Refresh response received');

              String? newAccessToken;
              final dynamic responseData = refreshResponse.data;

              if (responseData is String) {
                newAccessToken = responseData;
              } else if (responseData is Map) {
                newAccessToken =
                    responseData['access']?.toString() ??
                    responseData['token']?.toString() ??
                    responseData['accessToken']?.toString();
              }

              if (newAccessToken != null && newAccessToken.isNotEmpty) {
                _logger.i(
                  'Token refresh successful, saving new token and retrying original request.',
                );
                await _prefs.setString('token', newAccessToken);

                // Update the failed request with the new token
                e.requestOptions.headers['Authorization'] =
                    'Bearer $newAccessToken';

                // Retry the failed request using the original dio instance
                final retryResponse = await dio.fetch(e.requestOptions);
                return handler.resolve(retryResponse);
              } else {
                _logger.e(
                  'Refresh succeeded but could not parse new access token.',
                );
                return handler.next(e);
              }
            } catch (refreshError) {
              _logger.e('Token refresh failed: $refreshError');
              return handler.next(e); // Pass the original 401 error down
            }
          }
          return handler.next(e);
        },
      ),
    );

    return dio;
  }

  Future<void> _executeRequestInterceptors(HttpClientRequest request) async {
    for (final interceptor in interceptors) {
      await interceptor.onRequest(request);
    }
  }

  Future<void> _executeErrorInterceptors(HttpClientException exception) async {
    for (final interceptor in interceptors) {
      await interceptor.onError(exception);
    }
  }

  HttpClientException _getErrorMessage(DioException e) {
    String message = 'An unknown error occurred';
    int? statusCode;
    List<dynamic>? errors;
    dynamic data;

    if (e.response != null) {
      statusCode = e.response?.statusCode;
      data = e.response?.data;

      if (data is Map<String, dynamic>) {
        message = data['message'] ?? e.message ?? 'Unknown error';
        if (data['errors'] is List) {
          errors = data['errors'];
        }
      } else if (data is String) {
        message = data;
      }
    } else {
      message = e.message ?? 'Connection error';
    }

    return HttpClientException(
      message: message,
      statusCode: statusCode,
      data: data,
      errors: errors,
    );
  }

  Future<void> _handleError(HttpClientException error) async {
    _logger.e(
      'HTTP Request Error: ${error.message} (Status: ${error.statusCode})',
    );
    await _executeErrorInterceptors(error);

    if (error.statusCode == 401) {
      _logger.w(
        'Unauthorized (401) detected. Clearing session and redirecting to /auth.',
      );
      // Unauthorized: clear storage and redirect
      await _prefs.remove('token');

      // Redirect to auth using GoRouter
      appRouter.go('/auth');
    }
    throw error;
  }

  Future<dynamic> _requestHandler(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      final error = _getErrorMessage(e);
      await _handleError(error);
    } catch (e) {
      _logger.e('Unexpected HTTP request error: $e');
      throw HttpClientException(message: 'Unexpected error: $e');
    }
  }

  Map<String, dynamic> _mergeHeaders(Map<String, dynamic>? requestHeaders) {
    final merged = Map<String, dynamic>.from(headers);
    if (requestHeaders != null) {
      merged.addAll(requestHeaders);
    }

    // Inject token if available
    final token = _prefs.getString('token');
    if (token != null && token.isNotEmpty) {
      merged['Authorization'] = 'Bearer $token';
    }
    return merged;
  }

  @override
  Future<dynamic> get(
    String url, {
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) async {
    _logger.i('GET $url');
    final mergedHeaders = _mergeHeaders(headers);
    final req = HttpClientRequest(
      url: url,
      method: 'GET',
      queryParameters: queryParameters,
      headers: mergedHeaders,
    );
    await _executeRequestInterceptors(req);

    return _requestHandler(
      () => _dio.get(
        req.url,
        queryParameters: req.queryParameters,
        options: Options(headers: req.headers),
      ),
    );
  }

  @override
  Future<dynamic> post(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) async {
    _logger.i('POST $url');
    final mergedHeaders = _mergeHeaders(headers);
    final req = HttpClientRequest(
      url: url,
      method: 'POST',
      queryParameters: queryParameters,
      headers: mergedHeaders,
      data: data,
    );
    await _executeRequestInterceptors(req);

    return _requestHandler(
      () => _dio.post(
        req.url,
        data: req.data,
        queryParameters: req.queryParameters,
        options: Options(headers: req.headers),
      ),
    );
  }

  @override
  Future<dynamic> put(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) async {
    _logger.i('PUT $url');
    final mergedHeaders = _mergeHeaders(headers);
    final req = HttpClientRequest(
      url: url,
      method: 'PUT',
      queryParameters: queryParameters,
      headers: mergedHeaders,
      data: data,
    );
    await _executeRequestInterceptors(req);

    return _requestHandler(
      () => _dio.put(
        req.url,
        data: req.data,
        queryParameters: req.queryParameters,
        options: Options(headers: req.headers),
      ),
    );
  }

  @override
  Future<dynamic> delete(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) async {
    _logger.i('DELETE $url');
    final mergedHeaders = _mergeHeaders(headers);
    final req = HttpClientRequest(
      url: url,
      method: 'DELETE',
      queryParameters: queryParameters,
      headers: mergedHeaders,
      data: data,
    );
    await _executeRequestInterceptors(req);

    return _requestHandler(
      () => _dio.delete(
        req.url,
        data: req.data,
        queryParameters: req.queryParameters,
        options: Options(headers: req.headers),
      ),
    );
  }

  @override
  void close() {
    _logger.d('Closing DioHttpClient');
    _dio.close();
  }
}
