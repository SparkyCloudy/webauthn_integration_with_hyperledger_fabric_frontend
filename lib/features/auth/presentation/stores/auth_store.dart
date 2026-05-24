import 'package:flutter/widgets.dart' show Widget;
import 'package:flutter_triple/flutter_triple.dart' show Store;
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart'
    show
        AuthenticationEventException,
        AuthenticationEventSignIn,
        AuthenticationEventSignOut;
import 'package:jwt_decoder/jwt_decoder.dart' show JwtDecoder;
import 'package:logger/logger.dart' show Logger;

import '../../auth_module.dart' show AuthModule;
import '../../data/models/user_model.dart' show UserModel;
import '../../domain/usecases/auth_usecases.dart'
    show
        // AttemptLightweightAuthUseCase,
        AuthenticateWithBackendUseCase,
        CacheAccessTokenUseCase,
        ClearCacheUseCase,
        GetCachedUserUseCase,
        GetWebButtonUseCase,
        IsEnrollmentCompletedUseCase,
        ListenAuthEventsUseCase,
        MarkEnrollmentCompletedUseCase,
        SignOutUseCase;
import 'auth_state.dart' show AuthState;

class AuthStore extends Store<AuthState> {
  static const _maxEnrollmentAttempts = 5;
  static const Set<String> _allowedEmailDomains = {'gmail.com', 'pnb.ac.id'};

  final Logger _logger;
  final module = AuthModule();

  AuthStore(this._logger) : super(AuthState()) {
    _loadCachedUser();
    _initializeEvents();
  }

  void _loadCachedUser() {
    final getCachedUserUseCase = module.get<GetCachedUserUseCase>();
    final user = getCachedUserUseCase.call();
    if (user != null) {
      _logger.i('Loaded cached user: ${user.email}');
      update(AuthState(user: user));
    } else {
      _logger.d('No cached user found.');
    }
  }

  void _initializeEvents() {
    final listenAuthEvents = module.get<ListenAuthEventsUseCase>();
    // final attemptLightweightAuth = module.get<AttemptLightweightAuthUseCase>();

    listenAuthEvents()
        .listen((event) {
          if (event is AuthenticationEventSignIn) {
            _logger.i('Received AuthenticationEventSignIn from Google');
            _handleSignInSuccess(event);
          } else if (event is AuthenticationEventSignOut) {
            _logger.i('Received AuthenticationEventSignOut from Google');
            _handleSignOutSuccess();
          } else if (event is AuthenticationEventException) {
            _logger.w('Received AuthenticationEventException from Google');
            _handleSignInException(event);
          }
        })
        .onError((error) {
          _logger.e('Error listening to auth events: $error');
          setError(Exception(error.toString()));
        });

    // attemptLightweightAuth.call();
  }

  Future<void> _handleSignInSuccess(AuthenticationEventSignIn event) async {
    setLoading(true);
    try {
      final googleIdToken = event.authenticationTokens.idToken;

      if (googleIdToken == null) {
        _logger.e('Google Sign-In failed to provide an ID token.');
        throw Exception('Google Sign-In failed to provide an ID token.');
      }

      final googlePayload = JwtDecoder.decode(googleIdToken);
      final email = googlePayload['email']?.toString();
      if (email == null || !_isAllowedEmailDomain(email)) {
        _logger.w('Blocked login from unsupported domain: $email');
        throw Exception(
          'This account is not allowed. Use @gmail.com or @pnb.ac.id.',
        );
      }

      _logger.d('Exchanging Google ID Token for custom backend Access Token');
      final authUseCase = module.get<AuthenticateWithBackendUseCase>();
      final token = await authUseCase.call(googleIdToken);
      final Map<String, dynamic> decodedPayload = JwtDecoder.decode(
        token.access,
      );
      _logger.i(
        'Successfully authenticated with backend. Decoded JWT payload: $decodedPayload',
      );

      _logger.d('Caching user model locally');
      final cacheAccessTokenUseCase = module.get<CacheAccessTokenUseCase>();
      final isEnrollmentCompletedUseCase = module
          .get<IsEnrollmentCompletedUseCase>();
      final userModel = UserModel.fromJson(decodedPayload);
      final resolvedRole = _resolveUserRole(decodedPayload);
      final resolvedUser = userModel.copyWith(
        role: resolvedRole,
        isEnrollmentCompleted:
            userModel.isEnrollmentCompleted ||
            isEnrollmentCompletedUseCase.call(userModel.id),
      );

      await cacheAccessTokenUseCase.call(token);

      _logger.i('User authentication fully completed.');
      update(AuthState(user: resolvedUser));
    } catch (e) {
      _logger.e('Failed to authenticate with backend: $e');
      setError(Exception('Failed to authenticate with backend: $e'));
      // Optional: Sign out from Google if backend auth fails to maintain consistency
      final signOutUseCase = module.get<SignOutUseCase>();
      await signOutUseCase.call();
    } finally {
      setLoading(false);
    }
  }

  Future<void> _handleSignOutSuccess() async {
    _logger.i('Clearing local cache due to sign out.');
    final useCase = module.get<ClearCacheUseCase>();
    await useCase.call();
    update(AuthState());
  }

  Future<void> _handleSignInException(
    AuthenticationEventException event,
  ) async {
    _logger.e('Sign in exception: ${event.exception}');
    setError(Exception(event.exception.toString()));
  }

  Future<void> signOut() async {
    _logger.i('Initiating sign out process.');
    final useCase = module.get<SignOutUseCase>();
    setLoading(true);
    try {
      await useCase.call();
    } catch (e) {
      _logger.e('Error during sign out: $e');
      setError(Exception(e.toString()));
    } finally {
      setLoading(false);
    }
  }

  Future<void> submitEnrollmentCredentials({
    required String enrollmentId,
    required String enrollmentSecret,
  }) async {
    if (state.user == null) {
      setError(Exception('Sign in is required before enrollment.'));
      return;
    }
    if (state.user!.isEnrollmentCompleted) {
      setError(Exception('Enrollment is already completed for this account.'));
      return;
    }
    if (state.isEnrollmentLocked) {
      setError(
        Exception(
          'Enrollment is locked. Ask admin to re-issue enrollment credentials.',
        ),
      );
      return;
    }

    final normalizedId = enrollmentId.trim();
    final normalizedSecret = enrollmentSecret.trim();
    if (normalizedId.isEmpty || normalizedSecret.isEmpty) {
      _registerEnrollmentFailure('Enrollment ID and secret are required.');
      return;
    }
    if (normalizedSecret.length < 8) {
      _registerEnrollmentFailure(
        'Enrollment secret must be at least 8 characters.',
      );
      return;
    }

    update(
      state.copyWith(
        hasSubmittedEnrollmentInfo: true,
        pendingEnrollmentId: normalizedId,
      ),
    );
  }

  Future<void> completeFirstDeviceSetup() async {
    final currentUser = state.user;
    if (currentUser == null) {
      setError(Exception('Sign in is required before device verification.'));
      return;
    }
    if (!state.hasSubmittedEnrollmentInfo ||
        state.pendingEnrollmentId == null) {
      setError(Exception('Submit enrollment credentials before this step.'));
      return;
    }
    if (state.isEnrollmentLocked) {
      setError(
        Exception(
          'Enrollment is locked. Ask admin to re-issue enrollment credentials.',
        ),
      );
      return;
    }

    setLoading(true);
    try {
      final markEnrollmentCompletedUseCase = module
          .get<MarkEnrollmentCompletedUseCase>();
      await markEnrollmentCompletedUseCase.call(currentUser.id);

      final updatedUser = UserModel(
        id: currentUser.id,
        email: currentUser.email,
        displayName: currentUser.displayName,
        picture: currentUser.picture,
        role: currentUser.role,
        isEnrollmentCompleted: true,
      );

      update(
        state.copyWith(
          user: updatedUser,
          hasSubmittedEnrollmentInfo: false,
          enrollmentAttemptCount: 0,
          isEnrollmentLocked: false,
          clearPendingEnrollmentId: true,
        ),
      );
    } catch (e) {
      _logger.e('Failed to finalize device setup: $e');
      setError(Exception('Failed to finalize device setup: $e'));
    } finally {
      setLoading(false);
    }
  }

  int get maxEnrollmentAttempts => _maxEnrollmentAttempts;

  int get remainingEnrollmentAttempts =>
      _maxEnrollmentAttempts - state.enrollmentAttemptCount;

  Widget renderWebButton() {
    final useCase = module.get<GetWebButtonUseCase>();
    return useCase.call();
  }

  bool _isAllowedEmailDomain(String email) {
    final parts = email.toLowerCase().split('@');
    if (parts.length != 2) {
      return false;
    }
    return _allowedEmailDomains.contains(parts[1]);
  }

  String _resolveUserRole(Map<String, dynamic> payload) {
    final role = payload['role'];
    if (role is String && role.trim().isNotEmpty) {
      return role.trim().toLowerCase();
    }
    final roles = payload['roles'];
    if (roles is List && roles.isNotEmpty) {
      final firstRole = roles.first.toString().trim().toLowerCase();
      if (firstRole.isNotEmpty) {
        return firstRole;
      }
    }
    return 'student';
  }

  void _registerEnrollmentFailure(String message) {
    final attempts = state.enrollmentAttemptCount + 1;
    final isLocked = attempts >= _maxEnrollmentAttempts;
    final remainingAttempts = _maxEnrollmentAttempts - attempts;

    update(
      state.copyWith(
        enrollmentAttemptCount: attempts,
        isEnrollmentLocked: isLocked,
        hasSubmittedEnrollmentInfo: false,
        clearPendingEnrollmentId: true,
      ),
    );

    if (isLocked) {
      setError(
        Exception(
          'Enrollment locked after $_maxEnrollmentAttempts attempts. '
          'Ask admin to re-issue credentials.',
        ),
      );
      return;
    }

    setError(Exception('$message Remaining attempts: $remainingAttempts.'));
  }

  @override
  Future<void> destroy() async {
    module.dispose();
    return super.destroy();
  }
}
