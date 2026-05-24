import '../entities/admin_user_management_result_entity.dart'
    show AdminUserManagementResultEntity;
import '../repositories/admin_user_management_repository.dart'
    show AdminUserManagementRepository;

class RegisterUserUseCase {
  final AdminUserManagementRepository repository;

  RegisterUserUseCase(this.repository);

  Future<AdminUserManagementResultEntity> call({
    required String email,
    required String role,
  }) {
    return repository.registerUser(email: email, role: role);
  }
}
