import 'package:flutter/widgets.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import '../../data/models/auth_model.dart' show AuthenticationToken;
import '../../data/models/enrollment_submit_request_model.dart' show EnrollmentSubmitRequestModel;
import '../../data/models/enrollment_submit_response_model.dart' show EnrollmentSubmitResponseModel;
import '../entities/user_entity.dart' show UserEntity;
import '../repositories/auth_repository.dart' show AuthRepository;

class GetCachedUserUseCase {
  final AuthRepository repository;
  GetCachedUserUseCase(this.repository);
  UserEntity? call() => repository.getCachedUser();
}

class SignOutUseCase {
  final AuthRepository repository;
  SignOutUseCase(this.repository);
  Future<void> call() => repository.signOut();
}

class ListenAuthEventsUseCase {
  final AuthRepository repository;
  ListenAuthEventsUseCase(this.repository);
  Stream<AuthenticationEvent> call() => repository.authenticationEvents;
}

class AttemptLightweightAuthUseCase {
  final AuthRepository repository;
  AttemptLightweightAuthUseCase(this.repository);
  Future<void> call() => repository.attemptLightweightAuthentication();
}

class CacheAccessTokenUseCase {
  final AuthRepository repository;
  CacheAccessTokenUseCase(this.repository);
  Future<void> call(AuthenticationToken token) =>
      repository.cacheAuthenticationToken(token);
}

class IsEnrollmentCompletedUseCase {
  final AuthRepository repository;
  IsEnrollmentCompletedUseCase(this.repository);
  bool call(String userId) => repository.isEnrollmentCompleted(userId);
}

class MarkEnrollmentCompletedUseCase {
  final AuthRepository repository;
  MarkEnrollmentCompletedUseCase(this.repository);
  Future<void> call(String userId) =>
      repository.markEnrollmentCompleted(userId);
}

class ClearCacheUseCase {
  final AuthRepository repository;
  ClearCacheUseCase(this.repository);
  Future<void> call() => repository.clearCache();
}

class GetWebButtonUseCase {
  final AuthRepository repository;
  GetWebButtonUseCase(this.repository);
  Widget call() => repository.renderWebButton();
}

class AuthenticateWithBackendUseCase {
  final AuthRepository repository;
  AuthenticateWithBackendUseCase(this.repository);
  Future<AuthenticationToken> call(String googleIdToken) =>
      repository.authenticateWithBackend(googleIdToken);
}

class SubmitEnrollmentUseCase {
  final AuthRepository repository;
  SubmitEnrollmentUseCase(this.repository);
  Future<EnrollmentSubmitResponseModel> call(EnrollmentSubmitRequestModel request) =>
      repository.submitEnrollment(request);
}

class GetCurrentUserUseCase {
  final AuthRepository repository;
  GetCurrentUserUseCase(this.repository);
  Future<UserEntity> call() => repository.getCurrentUser();
}
