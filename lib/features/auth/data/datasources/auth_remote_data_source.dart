import 'package:flutter/widgets.dart' show Widget;
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart'
    show
        AttemptLightweightAuthenticationParameters,
        AuthenticationEvent,
        SignOutParams;
import 'package:google_sign_in_web/google_sign_in_web.dart'
    as web
    show GoogleSignInPlugin;
import 'package:logger/logger.dart' show Logger;
import 'package:siakad_web/core/network/http_client.dart' show HttpClient;

import '../models/auth_model.dart' show AuthenticationToken;
import '../models/enrollment_submit_request_model.dart' show EnrollmentSubmitRequestModel;
import '../models/enrollment_submit_response_model.dart' show EnrollmentSubmitResponseModel;
import '../models/user_model.dart' show UserModel;

abstract class AuthRemoteDataSource {
  Stream<AuthenticationEvent> get authenticationEvents;
  Future<void> attemptLightweightAuthentication();
  Future<void> signOut();
  Widget renderWebButton();
  Future<AuthenticationToken> authenticateWithBackend(String googleIdToken);
  Future<EnrollmentSubmitResponseModel> submitEnrollment(EnrollmentSubmitRequestModel request);
  Future<UserModel> getCurrentUser();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Logger _logger;
  final web.GoogleSignInPlugin googleSignInPlugin;
  final HttpClient httpClient;

  AuthRemoteDataSourceImpl(
    this._logger,
    this.googleSignInPlugin,
    this.httpClient,
  );

  @override
  Stream<AuthenticationEvent> get authenticationEvents =>
      googleSignInPlugin.authenticationEvents;

  @override
  Future<void> attemptLightweightAuthentication() async {
    _logger.d('Attempting lightweight authentication (One Tap)');
    await googleSignInPlugin.attemptLightweightAuthentication(
      AttemptLightweightAuthenticationParameters(),
    );
  }

  @override
  Future<void> signOut() async {
    _logger.i('Signing out from Google');
    await googleSignInPlugin.signOut(SignOutParams());
  }

  @override
  Widget renderWebButton() {
    return googleSignInPlugin.renderButton();
  }

  @override
  Future<AuthenticationToken> authenticateWithBackend(
    String googleIdToken,
  ) async {
    _logger.i('Authenticating with backend using Google ID Token');
    _logger.d('Google ID Token: $googleIdToken');

    final response = await httpClient.post(
      '/auth/google',
      data: {'id_token': googleIdToken},
    );
    final token = AuthenticationToken.fromJson(response);
    _logger.i('Backend authentication successful');
    _logger.d('Received Access Token: ${token.access}');

    return token;
  }

  @override
  Future<EnrollmentSubmitResponseModel> submitEnrollment(
    EnrollmentSubmitRequestModel request,
  ) async {
    _logger.i('Submitting enrollment for: ${request.enrollmentId}');
    final response = await httpClient.post(
      '/auth/enrollment/submit',
      data: request.toJson(),
    );
    return EnrollmentSubmitResponseModel.fromJson(
        Map<String, dynamic>.from(response));
  }

  @override
  Future<UserModel> getCurrentUser() async {
    _logger.i('Fetching current user');
    final response = await httpClient.get('/users/me');
    return UserModel.fromJson(Map<String, dynamic>.from(response));
  }
}
