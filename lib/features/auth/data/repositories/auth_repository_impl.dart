import 'package:flutter/widgets.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import '../../domain/entities/user_entity.dart' show UserEntity;
import '../../domain/repositories/auth_repository.dart' show AuthRepository;
import '../datasources/auth_local_data_source.dart' show AuthLocalDataSource;
import '../datasources/auth_remote_data_source.dart' show AuthRemoteDataSource;
import '../models/auth_model.dart' show AuthenticationToken;
import '../models/enrollment_submit_request_model.dart' show EnrollmentSubmitRequestModel;
import '../models/enrollment_submit_response_model.dart' show EnrollmentSubmitResponseModel;

class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDataSource localDataSource;
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl(this.localDataSource, this.remoteDataSource);

  @override
  UserEntity? getCachedUser() => localDataSource.getCachedUser();

  @override
  Future<void> cacheAuthenticationToken(AuthenticationToken token) async {
    await localDataSource.cacheUser(token);
  }

  @override
  bool isEnrollmentCompleted(String userId) {
    return localDataSource.isEnrollmentCompleted(userId);
  }

  @override
  Future<void> markEnrollmentCompleted(String userId) async {
    await localDataSource.markEnrollmentCompleted(userId);
  }

  @override
  Future<void> clearCache() async {
    await localDataSource.clearCache();
  }

  @override
  Stream<AuthenticationEvent> get authenticationEvents =>
      remoteDataSource.authenticationEvents;

  @override
  Future<void> attemptLightweightAuthentication() async {
    await remoteDataSource.attemptLightweightAuthentication();
  }

  @override
  Future<void> signOut() async {
    await remoteDataSource.signOut();
  }

  @override
  Widget renderWebButton() {
    return remoteDataSource.renderWebButton();
  }

  @override
  Future<AuthenticationToken> authenticateWithBackend(
    String googleIdToken,
  ) async {
    final token = await remoteDataSource.authenticateWithBackend(googleIdToken);
    return token;
  }

  @override
  Future<EnrollmentSubmitResponseModel> submitEnrollment(EnrollmentSubmitRequestModel request) async {
    return remoteDataSource.submitEnrollment(request);
  }

  @override
  Future<UserEntity> getCurrentUser() async {
    return remoteDataSource.getCurrentUser();
  }
}
