import 'package:flutter/widgets.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import '../../data/models/auth_model.dart' show AuthenticationToken;
import '../../data/models/enrollment_submit_request_model.dart' show EnrollmentSubmitRequestModel;
import '../../data/models/enrollment_submit_response_model.dart' show EnrollmentSubmitResponseModel;
import '../entities/user_entity.dart';

abstract class AuthRepository {
  UserEntity? getCachedUser();
  Future<void> cacheAuthenticationToken(AuthenticationToken token);
  bool isEnrollmentCompleted(String userId);
  Future<void> markEnrollmentCompleted(String userId);
  Future<void> clearCache();
  Stream<AuthenticationEvent> get authenticationEvents;
  Future<void> attemptLightweightAuthentication();
  Future<void> signOut();
  Widget renderWebButton();
  Future<AuthenticationToken> authenticateWithBackend(String googleIdToken);
  Future<EnrollmentSubmitResponseModel> submitEnrollment(EnrollmentSubmitRequestModel request);
  Future<UserEntity> getCurrentUser();
}
