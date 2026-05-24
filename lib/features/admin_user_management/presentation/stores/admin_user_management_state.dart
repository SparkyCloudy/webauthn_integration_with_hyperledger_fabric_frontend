import '../../domain/entities/admin_user_management_result_entity.dart'
    show AdminUserManagementResultEntity;

enum AdminUserManagementSubmissionStatus { idle, submitting, success, error }

class AdminUserManagementState {
  final String selectedRole;
  final AdminUserManagementSubmissionStatus submissionStatus;
  final String? message;
  final AdminUserManagementResultEntity? result;

  const AdminUserManagementState({
    this.selectedRole = 'STUDENT',
    this.submissionStatus = AdminUserManagementSubmissionStatus.idle,
    this.message,
    this.result,
  });

  bool get isSubmitting =>
      submissionStatus == AdminUserManagementSubmissionStatus.submitting;

  bool get hasError =>
      submissionStatus == AdminUserManagementSubmissionStatus.error &&
      message != null;

  bool get hasSuccessResult =>
      submissionStatus == AdminUserManagementSubmissionStatus.success &&
      result != null;

  AdminUserManagementState copyWith({
    String? selectedRole,
    AdminUserManagementSubmissionStatus? submissionStatus,
    String? message,
    AdminUserManagementResultEntity? result,
    bool clearMessage = false,
    bool clearResult = false,
  }) {
    return AdminUserManagementState(
      selectedRole: selectedRole ?? this.selectedRole,
      submissionStatus: submissionStatus ?? this.submissionStatus,
      message: clearMessage ? null : (message ?? this.message),
      result: clearResult ? null : (result ?? this.result),
    );
  }
}
