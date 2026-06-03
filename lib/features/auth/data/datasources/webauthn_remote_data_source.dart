import 'package:dio/dio.dart'
    show BaseOptions, Dio, DioException, Options, ResponseType;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:dio/browser.dart' show BrowserHttpClientAdapter;
import 'package:flutter_dotenv/flutter_dotenv.dart' show dotenv;
import 'package:logger/logger.dart' show Logger;
import 'package:shared_preferences/shared_preferences.dart'
    show SharedPreferencesWithCache;

import 'package:jwt_decoder/jwt_decoder.dart' show JwtDecoder;

import '../../../../core/network/http_client_exception.dart'
    show HttpClientException;
import '../models/auth_model.dart' show AuthenticationToken;

abstract class WebAuthnRemoteDataSource {
  Future<Map<String, dynamic>> fetchRegistrationOptions();
  Future<Map<String, dynamic>> finalizeRegistration({
    required Map<String, dynamic> credential,
    required String label,
  });
  Future<Map<String, dynamic>> fetchAuthenticationOptions();
  Future<AuthenticationToken> finalizeAuthentication(
    Map<String, dynamic> credential,
  );
}

class WebAuthnRemoteDataSourceImpl implements WebAuthnRemoteDataSource {
  final Logger _logger;
  final SharedPreferencesWithCache _prefs;
  late final Dio _dio;

  WebAuthnRemoteDataSourceImpl(this._logger, this._prefs) {
    _dio = _buildClient();
  }

  Dio _buildClient() {
    final dio = Dio(
      BaseOptions(
        baseUrl: _resolveAuthBaseUrl(),
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        responseType: ResponseType.json,
      ),
    );
    if (kIsWeb) {
      dio.httpClientAdapter = BrowserHttpClientAdapter(withCredentials: true);
    }
    return dio;
  }

  // Spring Security WebAuthn endpoints live at the servlet root, not under /api.
  // Strip a trailing /api from API_BASE_URL, or honor an explicit override.
  String _resolveAuthBaseUrl() {
    final api = dotenv.env['API_BASE_URL'] ?? 'http://localhost:8080';
    return api.replaceFirst(RegExp(r'/api/?$'), '');
  }

  Future<void> _checkAndRefreshSession() async {
    final token = _prefs.getString('token');
    if (token == null || token.isEmpty) {
      _logger.w('No token found in preferences.');
      return;
    }

    try {
      final isExpired = JwtDecoder.isExpired(token);
      if (isExpired) {
        _logger.i('Token is expired, refreshing before WebAuthn operation...');
        await _performTokenRefresh();
      }
    } catch (e) {
      _logger.w('Error checking/decoding token: $e');
    }
  }

  Future<void> _performTokenRefresh() async {
    final api = dotenv.env['API_BASE_URL'] ?? 'http://localhost:8080';
    final refreshDio = Dio(
      BaseOptions(
        baseUrl: api,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        responseType: ResponseType.json,
      ),
    );
    if (kIsWeb) {
      refreshDio.httpClientAdapter = BrowserHttpClientAdapter(
        withCredentials: true,
      );
    }

    _logger.i('POST $api/auth/refresh');
    final response = await refreshDio.post('/auth/refresh');
    final dynamic responseData = response.data;
    String? newAccessToken;
    if (responseData is String) {
      newAccessToken = responseData;
    } else if (responseData is Map) {
      newAccessToken =
          responseData['access']?.toString() ??
          responseData['token']?.toString() ??
          responseData['accessToken']?.toString();
    }

    if (newAccessToken != null && newAccessToken.isNotEmpty) {
      _logger.i('Token refreshed successfully in WebAuthn datasource');
      await _prefs.setString('token', newAccessToken);
    } else {
      throw Exception('Failed to parse access token from refresh response');
    }
  }

  Map<String, dynamic> _authHeader() {
    final token = _prefs.getString('token');
    if (token != null && token.isNotEmpty) {
      return {'Authorization': 'Bearer $token'};
    }
    return const {};
  }

  HttpClientException _mapDioError(DioException e) {
    int? code;
    String message = e.message ?? 'Unknown error';
    List<dynamic>? errors;
    dynamic data;
    if (e.response != null) {
      code = e.response!.statusCode;
      data = e.response!.data;
      if (data is Map<String, dynamic>) {
        message = data['message']?.toString() ?? message;
        if (data['errors'] is List) errors = data['errors'] as List;
      } else if (data is String && data.isNotEmpty) {
        message = data;
      }
    }
    return HttpClientException(
      message: message,
      statusCode: code,
      data: data,
      errors: errors,
    );
  }

  @override
  Future<Map<String, dynamic>> fetchRegistrationOptions() async {
    await _checkAndRefreshSession();
    _logger.i('POST /webauthn/register/options');
    try {
      final res = await _dio.post(
        '/webauthn/register/options',
        options: Options(headers: _authHeader()),
      );
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        _logger.w(
          '401 on /webauthn/register/options. Trying manual refresh and retry.',
        );
        try {
          await _performTokenRefresh();
          final res = await _dio.post(
            '/webauthn/register/options',
            options: Options(headers: _authHeader()),
          );
          return Map<String, dynamic>.from(res.data as Map);
        } catch (refreshErr) {
          _logger.e('Refresh or retry failed: $refreshErr');
        }
      }
      throw _mapDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> finalizeRegistration({
    required Map<String, dynamic> credential,
    required String label,
  }) async {
    await _checkAndRefreshSession();
    _logger.i('POST /webauthn/register');
    try {
      final res = await _dio.post(
        '/webauthn/register',
        data: {
          'publicKey': {'credential': credential, 'label': label},
        },
        options: Options(headers: _authHeader()),
      );
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        _logger.w(
          '401 on /webauthn/register. Trying manual refresh and retry.',
        );
        try {
          await _performTokenRefresh();
          final res = await _dio.post(
            '/webauthn/register',
            data: {
              'publicKey': {'credential': credential, 'label': label},
            },
            options: Options(headers: _authHeader()),
          );
          return Map<String, dynamic>.from(res.data as Map);
        } catch (refreshErr) {
          _logger.e('Refresh or retry failed: $refreshErr');
        }
      }
      throw _mapDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> fetchAuthenticationOptions() async {
    _logger.i('POST /webauthn/authenticate/options');
    try {
      final res = await _dio.post(
        '/webauthn/authenticate/options',
        options: Options(headers: _authHeader()),
      );
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<AuthenticationToken> finalizeAuthentication(
    Map<String, dynamic> credential,
  ) async {
    _logger.i('POST /login/webauthn');
    try {
      final res = await _dio.post('/login/webauthn', data: credential);
      final data = res.data;
      _logger.d('Login response body: $data');
      String? access;
      if (data is String && data.isNotEmpty) {
        access = data;
      } else if (data is Map) {
        access =
            data['access']?.toString() ??
            data['accessToken']?.toString() ??
            data['access_token']?.toString() ??
            data['token']?.toString();
      }
      if (access == null || access.isEmpty) {
        final isSpringDefault = data is Map && data['authenticated'] == true;
        throw HttpClientException(
          message: isSpringDefault
              ? 'Passkey assertion verified by Spring, but no JWT was '
                    'returned (got the default '
                    '{authenticated:true,redirectUrl} response). Implement a '
                    'custom AuthenticationSuccessHandler on '
                    'WebAuthnAuthenticationFilter that writes '
                    '{"access":"<jwt>","refresh":"<jwt>"} — PRD backend delta B3.'
              : 'WebAuthn login succeeded but no access token was returned. '
                    'Wire up a custom AuthenticationSuccessHandler on '
                    'WebAuthnAuthenticationFilter that writes {"access":"<jwt>"} '
                    '(PRD backend delta B3).',
          statusCode: res.statusCode,
          data: data,
        );
      }
      return AuthenticationToken(access: access);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }
}
