import '../../domain/entities/admin_user_management_result_entity.dart'
    show AdminUserManagementResultEntity;
import '../../domain/repositories/admin_user_management_repository.dart'
    show AdminUserManagementRepository;
import '../datasources/admin_user_management_remote_data_source.dart'
    show AdminUserManagementRemoteDataSource;

class AdminUserManagementRepositoryImpl implements AdminUserManagementRepository {
  final AdminUserManagementRemoteDataSource remoteDataSource;

  AdminUserManagementRepositoryImpl(this.remoteDataSource);

  @override
  Future<AdminUserManagementResultEntity> registerUser({
    required String email,
    required String role,
  }) {
    return remoteDataSource.registerUser(email: email, role: role);
  }
}
