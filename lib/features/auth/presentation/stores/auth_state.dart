import 'package:siakad_web/features/wallet/domain/entities/wallet_entity.dart' show WalletEntity;
import '../../domain/entities/user_entity.dart';

class AuthState {
  final UserEntity? user;
  final bool hasSubmittedEnrollmentInfo;
  final int enrollmentAttemptCount;
  final bool isEnrollmentLocked;
  final String? pendingEnrollmentId;
  final WalletEntity? wallet;

  AuthState({
    this.user,
    this.hasSubmittedEnrollmentInfo = false,
    this.enrollmentAttemptCount = 0,
    this.isEnrollmentLocked = false,
    this.pendingEnrollmentId,
    this.wallet,
  });

  bool get isAuthenticated => user != null;
  bool get isPasskeyRegistered => user?.isPasskeyRegistered ?? false;
  bool get requiresEnrollment => isAuthenticated && !isPasskeyRegistered;

  AuthState copyWith({
    UserEntity? user,
    bool clearUser = false,
    bool? hasSubmittedEnrollmentInfo,
    int? enrollmentAttemptCount,
    bool? isEnrollmentLocked,
    String? pendingEnrollmentId,
    bool clearPendingEnrollmentId = false,
    WalletEntity? wallet,
    bool clearWallet = false,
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
      wallet: clearWallet ? null : (wallet ?? this.wallet),
    );
  }
}
