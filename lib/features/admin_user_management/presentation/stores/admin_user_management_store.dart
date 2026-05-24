import 'package:flutter_triple/flutter_triple.dart' show Store;
import 'package:logger/logger.dart' show Logger;
import 'package:siakad_web/core/network/http_client_exception.dart'
    show HttpClientException;

import '../../admin_user_management_module.dart' show AdminUserManagementModule;
import '../../domain/usecases/admin_user_management_usecases.dart'
    show RegisterUserUseCase;
import 'admin_user_management_state.dart'
    show AdminUserManagementState, AdminUserManagementSubmissionStatus;

class AdminUserManagementStore extends Store<AdminUserManagementState> {
  static const Set<String> _allowedEmailDomains = {'gmail.com', 'pnb.ac.id'};
  static const List<String> _allowedRoles = ['student', 'lecturer', 'admin'];

  final Logger _logger;
  final AdminUserManagementModule module = AdminUserManagementModule();

  AdminUserManagementStore(this._logger) : super(const AdminUserManagementState());

  List<String> get allowedRoles => _allowedRoles;

  void setSelectedRole(String role) {
    if (!_allowedRoles.contains(role.toLowerCase())) {
      _logger.w('Unsupported registration role attempted: $role');
      return;
    }
    update(
      state.copyWith(
        selectedRole: role,
        submissionStatus: AdminUserManagementSubmissionStatus.idle,
        clearMessage: true,
      ),
    );
  }

  bool isAllowedEmailDomain(String email) {
    final parts = email.toLowerCase().split('@');
    if (parts.length != 2) {
      return false;
    }
    return _allowedEmailDomains.contains(parts[1]);
  }

  Future<void> submitUserRegistration({required String email}) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      _setValidationError('Email is required.');
      return;
    }
    if (!isAllowedEmailDomain(normalizedEmail)) {
      _setValidationError('Only @gmail.com and @pnb.ac.id domains are allowed.');
      return;
    }

    update(
      state.copyWith(
        submissionStatus: AdminUserManagementSubmissionStatus.submitting,
        clearMessage: true,
        clearResult: true,
      ),
    );

    final registerUserUseCase = module.get<RegisterUserUseCase>();
    try {
      final result = await registerUserUseCase.call(
        email: normalizedEmail,
        role: state.selectedRole,
      );
      final responseMessage = result.message?.trim() ?? '';
      final successMessage = responseMessage.isNotEmpty
          ? responseMessage
          : 'User ${result.data.email} was registered as ${result.data.role}.';

      update(
        state.copyWith(
          submissionStatus: AdminUserManagementSubmissionStatus.success,
          message: successMessage,
          result: result,
        ),
      );
    } on Exception catch (e) {
      _logger.e('Failed to provision admin identity: $e');
      update(
        state.copyWith(
          submissionStatus: AdminUserManagementSubmissionStatus.error,
          message: _readableErrorMessage(e),
          clearResult: true,
        ),
      );
    }
  }

  String _readableErrorMessage(Exception exception) {
    if (exception is HttpClientException) {
      return exception.message;
    }
    return exception.toString().replaceFirst('Exception: ', '');
  }

  void _setValidationError(String message) {
    update(
      state.copyWith(
        submissionStatus: AdminUserManagementSubmissionStatus.error,
        message: message,
        clearResult: true,
      ),
    );
  }

  @override
  Future<void> destroy() async {
    module.dispose();
    return super.destroy();
  }
}
