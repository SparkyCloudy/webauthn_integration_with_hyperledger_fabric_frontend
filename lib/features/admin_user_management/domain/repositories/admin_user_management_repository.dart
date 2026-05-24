import '../entities/admin_user_management_result_entity.dart'
    show AdminUserManagementResultEntity;

abstract class AdminUserManagementRepository {
  Future<AdminUserManagementResultEntity> registerUser({
    required String email,
    required String role,
  });
}
