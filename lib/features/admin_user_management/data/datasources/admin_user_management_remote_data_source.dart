import 'package:logger/logger.dart' show Logger;
import 'package:siakad_web/core/network/http_client.dart' show HttpClient;

import '../models/admin_user_management_result_model.dart'
    show AdminUserManagementResultModel;

abstract class AdminUserManagementRemoteDataSource {
  Future<AdminUserManagementResultModel> registerUser({
    required String email,
    required String role,
  });
}

class AdminUserManagementRemoteDataSourceImpl
    implements AdminUserManagementRemoteDataSource {
  final Logger _logger;
  final HttpClient _httpClient;

  AdminUserManagementRemoteDataSourceImpl(this._logger, this._httpClient);

  @override
  Future<AdminUserManagementResultModel> registerUser({
    required String email,
    required String role,
  }) async {
    _logger.i('Admin registration requested for email: $email, role: $role');

    final response = await _httpClient.post(
      '/users',
      data: {'email': email, 'role': role},
    );

    if (response is! Map) {
      throw Exception('Invalid registration response format.');
    }

    final result = AdminUserManagementResultModel.fromJson(
      Map<String, dynamic>.from(response),
    );
    _logger.i(
      'Admin registration completed. id=${result.data.id}, role=${result.data.role}',
    );
    return result;
  }
}
