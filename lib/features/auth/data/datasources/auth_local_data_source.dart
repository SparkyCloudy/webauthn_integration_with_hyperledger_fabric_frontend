import 'package:jwt_decoder/jwt_decoder.dart' show JwtDecoder;
import 'package:logger/logger.dart' show Logger;
import 'package:shared_preferences/shared_preferences.dart'
    show SharedPreferencesWithCache;

import '../models/auth_model.dart' show AuthenticationToken;
import '../models/user_model.dart' show UserModel;

abstract class AuthLocalDataSource {
  UserModel? getCachedUser();
  Future<void> cacheUser(AuthenticationToken token);
  bool isEnrollmentCompleted(String userId);
  Future<void> markEnrollmentCompleted(String userId);
  Future<void> clearCache();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  static const _tokenKey = 'token';
  static const _enrollmentKeyPrefix = 'enrollment_completed_';

  final SharedPreferencesWithCache _prefs;
  final Logger _logger;

  AuthLocalDataSourceImpl(this._logger, this._prefs);

  String _enrollmentKey(String userId) => '$_enrollmentKeyPrefix$userId';

  @override
  UserModel? getCachedUser() {
    final token = _prefs.getString(_tokenKey);

    if (token != null && token.isNotEmpty) {
      try {
        final Map<String, dynamic> decodedToken = JwtDecoder.decode(token);
        final decodedUser = UserModel.fromJson(decodedToken);
        final resolvedRole = _resolveUserRole(decodedToken);
        final isCompletedFromCache = isEnrollmentCompleted(decodedUser.id);
        final user = decodedUser.copyWith(
          role: resolvedRole,
          isEnrollmentCompleted:
              decodedUser.isEnrollmentCompleted || isCompletedFromCache,
        );
        _logger.d('Cached user found: ${user.displayName} (${user.email})');
        return user;
      } catch (e) {
        _logger.w('Failed to decode cached token: $e');
        return null;
      }
    }
    return null;
  }

  String _resolveUserRole(Map<String, dynamic> payload) {
    final role = payload['role'];
    if (role is String && role.trim().isNotEmpty) {
      return role.trim().toLowerCase();
    }
    final roles = payload['roles'];
    if (roles is List && roles.isNotEmpty) {
      final firstRole = roles.first.toString().trim().toLowerCase();
      if (firstRole.isNotEmpty) {
        return firstRole;
      }
    }
    return 'student';
  }

  @override
  Future<void> cacheUser(AuthenticationToken token) async {
    await _prefs.setString(_tokenKey, token.access);
    _logger.i('Authentication token cached successfully');
  }

  @override
  bool isEnrollmentCompleted(String userId) {
    return _prefs.getBool(_enrollmentKey(userId)) ?? false;
  }

  @override
  Future<void> markEnrollmentCompleted(String userId) async {
    await _prefs.setBool(_enrollmentKey(userId), true);
    _logger.i('Marked enrollment as completed for user: $userId');
  }

  @override
  Future<void> clearCache() async {
    await _prefs.remove(_tokenKey);
    _logger.i('Authentication cache cleared successfully');
  }
}
