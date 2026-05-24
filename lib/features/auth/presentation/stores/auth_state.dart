import '../../domain/entities/user_entity.dart';

class AuthState {
  final UserEntity? user;
  final bool hasSubmittedEnrollmentInfo;
  final int enrollmentAttemptCount;
  final bool isEnrollmentLocked;
  final String? pendingEnrollmentId;

  AuthState({
    this.user,
    this.hasSubmittedEnrollmentInfo = false,
    this.enrollmentAttemptCount = 0,
    this.isEnrollmentLocked = false,
    this.pendingEnrollmentId,
  });

  bool get isAuthenticated => user != null;
  bool get isEnrollmentCompleted => user?.isEnrollmentCompleted ?? false;
  bool get requiresEnrollment => isAuthenticated && !isEnrollmentCompleted;

  AuthState copyWith({
    UserEntity? user,
    bool clearUser = false,
    bool? hasSubmittedEnrollmentInfo,
    int? enrollmentAttemptCount,
    bool? isEnrollmentLocked,
    String? pendingEnrollmentId,
    bool clearPendingEnrollmentId = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      hasSubmittedEnrollmentInfo:
          hasSubmittedEnrollmentInfo ?? this.hasSubmittedEnrollmentInfo,
      enrollmentAttemptCount:
          enrollmentAttemptCount ?? this.enrollmentAttemptCount,
      isEnrollmentLocked: isEnrollmentLocked ?? this.isEnrollmentLocked,
      pendingEnrollmentId: clearPendingEnrollmentId
          ? null
          : (pendingEnrollmentId ?? this.pendingEnrollmentId),
    );
  }
}
