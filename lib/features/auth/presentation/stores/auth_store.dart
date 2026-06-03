import 'package:flutter/widgets.dart' show Widget;
import 'package:flutter_triple/flutter_triple.dart' show Store;
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart'
    show
        AuthenticationEventException,
        AuthenticationEventSignIn,
        AuthenticationEventSignOut;
import 'package:jwt_decoder/jwt_decoder.dart' show JwtDecoder;
import 'package:logger/logger.dart' show Logger;

import 'package:shared_preferences/shared_preferences.dart'
    show SharedPreferencesWithCache;
import 'package:siakad_web/core/network/http_client.dart' show HttpClient;
import 'package:siakad_web/core/network/http_client_interceptor.dart'
    show HttpClientInterceptor;
import 'package:siakad_web/core/network/http_client_request.dart'
    show HttpClientRequest;
import 'package:siakad_web/core/network/http_client_exception.dart'
    show HttpClientException;

import '../../auth_module.dart' show AuthModule;
import '../../data/models/enroll_request.dart' show EnrollRequest, EncryptedData;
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
        SignOutUseCase,
        SubmitEnrollmentUseCase;
import '../../domain/usecases/passkey_usecases.dart'
    show
        GetWebAuthnAuthenticationOptionsUseCase,
        GenerateEnrollmentKeysUseCase,
        DerivePrfKeyAndEncryptDekUseCase;
import 'auth_state.dart' show AuthState;
import 'package:siakad_web/features/wallet/wallet_module.dart' show WalletModule;
import 'package:siakad_web/features/wallet/domain/usecases/get_wallet_usecase.dart' show GetWalletUseCase;

class AuthStore extends Store<AuthState> {
  static const _maxEnrollmentAttempts = 5;
  static const Set<String> _allowedEmailDomains = {'gmail.com', 'pnb.ac.id'};

  final Logger _logger;
  final SharedPreferencesWithCache _prefs;
  final HttpClient _httpClient;
  final module = AuthModule();
  final _walletModule = WalletModule();

  AuthStore(
    this._logger,
    this._prefs,
    this._httpClient,
  ) : super(AuthState()) {
    _loadCachedUser();
    _initializeEvents();
    _httpClient.interceptors.add(_AuthInterceptor(this));
  }

  void _loadCachedUser() {
    final getCachedUserUseCase = module.get<GetCachedUserUseCase>();
    final user = getCachedUserUseCase.call();
    if (user != null) {
      _logger.i('Loaded cached user: ${user.email}');
      update(AuthState(user: user));
      if (user.isEnrollmentCompleted) {
        fetchWalletInfo();
      }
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
        isPasskeyRegistered:
            userModel.isPasskeyRegistered ||
            isEnrollmentCompletedUseCase.call(userModel.id),
      );

      await cacheAccessTokenUseCase.call(token);

      _logger.i('User authentication fully completed.');
      update(AuthState(user: resolvedUser));
      if (resolvedUser.isEnrollmentCompleted) {
        await fetchWalletInfo();
      }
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
    final currentUser = state.user;
    if (currentUser == null) {
      setError(Exception('Sign in is required before enrollment.'));
      return;
    }
    if (!currentUser.isPasskeyRegistered) {
      setError(Exception(
        'A registered passkey is required to secure your identity. '
        'Please register a passkey first.',
      ));
      return;
    }
    if (currentUser.isEnrollmentCompleted) {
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

    setLoading(true);
    try {
      _logger.i('Step 1: Generating EC key pair and CSR in browser');
      final generateKeysUseCase = module.get<GenerateEnrollmentKeysUseCase>();
      final genResult = await generateKeysUseCase.call(normalizedId);

      final publicKeyPem = genResult['publicKeyPem'] as String;
      final csrPem = genResult['certificateSigningRequest'] as String;
      final encPrivateKeyMap = Map<String, dynamic>.from(genResult['encryptedPrivateKey'] as Map);
      final dekHex = genResult['dekHex'] as String;

      _logger.i('Step 2: Fetching WebAuthn authentication options from backend');
      final getAuthOptionsUseCase = module.get<GetWebAuthnAuthenticationOptionsUseCase>();
      final authOptions = await getAuthOptionsUseCase.call();

      _logger.i('Step 3: Prompting user for passkey ceremony to derive KEK and encrypt DEK');
      final derivePrfKeyUseCase = module.get<DerivePrfKeyAndEncryptDekUseCase>();
      final prfResult = await derivePrfKeyUseCase.call(
        authOptions: authOptions,
        dekHex: dekHex,
      );

      final encDekMap = Map<String, dynamic>.from(prfResult['encryptedDek'] as Map);
      final credentialId = prfResult['credentialId'] as String;

      _logger.i('Step 4: Submitting complete enrollment payload to /fabric/enroll');
      final submitEnrollmentUseCase = module.get<SubmitEnrollmentUseCase>();
      final request = EnrollRequest(
        enrollmentId: normalizedId,
        enrollmentSecret: normalizedSecret,
        publicKeyPem: publicKeyPem,
        certificateSigningRequest: csrPem,
        encryptedPrivateKey: EncryptedData(
          ciphertext: encPrivateKeyMap['ciphertext'] as String,
          iv: encPrivateKeyMap['iv'] as String,
          tag: encPrivateKeyMap['tag'] as String,
        ),
        encryptedDek: EncryptedData(
          ciphertext: encDekMap['ciphertext'] as String,
          iv: encDekMap['iv'] as String,
          tag: encDekMap['tag'] as String,
        ),
        webauthnCredentialId: credentialId,
      );
      await submitEnrollmentUseCase.call(request);

      _logger.i('Enrollment submission succeeded');
      update(
        state.copyWith(
          hasSubmittedEnrollmentInfo: true,
          pendingEnrollmentId: normalizedId,
        ),
      );
    } catch (e) {
      _logger.e('Failed to submit enrollment credentials: $e');
      _registerEnrollmentFailure('Failed to submit enrollment credentials: $e');
    } finally {
      setLoading(false);
    }
  }

  Future<void> completeFirstDeviceSetup() async {
    final currentUser = state.user;
    if (currentUser == null) {
      setError(Exception('Sign in is required before device verification.'));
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
        isPasskeyRegistered: true,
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
      await fetchWalletInfo();
    } catch (e) {
      _logger.e('Failed to finalize device setup: $e');
      setError(Exception('Failed to finalize device setup: $e'));
    } finally {
      setLoading(false);
    }
  }

  void updatePasskeyRegisteredStatus(bool isRegistered) {
    final currentUser = state.user;
    if (currentUser != null && currentUser.isPasskeyRegistered != isRegistered) {
      final updatedUser = UserModel(
        id: currentUser.id,
        email: currentUser.email,
        displayName: currentUser.displayName,
        picture: currentUser.picture,
        role: currentUser.role,
        isEnrollmentCompleted: currentUser.isEnrollmentCompleted,
        isPasskeyRegistered: isRegistered,
      );
      update(state.copyWith(user: updatedUser));
      _logger.i('Dynamically updated passkey registration status to: $isRegistered');
    }
  }

  int get maxEnrollmentAttempts => _maxEnrollmentAttempts;

  int get remainingEnrollmentAttempts =>
      _maxEnrollmentAttempts - state.enrollmentAttemptCount;

  Future<bool> checkAndRefreshSession() async {
    final token = _prefs.getString('token');
    if (token == null || token.isEmpty) {
      _logger.d('No cached token found in SharedPreferences.');
      if (state.user != null) {
        update(AuthState());
      }
      return false;
    }

    try {
      if (!JwtDecoder.isExpired(token)) {
        _logger.d('Cached token is still valid.');
        if (state.user == null) {
          _loadCachedUser();
        }
        return true;
      }
    } catch (e) {
      _logger.w('Failed to decode/validate token expiry locally: $e');
      await _prefs.remove('token');
      update(AuthState());
      return false;
    }

    _logger.i('Access token is expired. Attempting asynchronous refresh...');
    try {
      final response = await _httpClient.post('/auth/refresh');
      String? newAccessToken;
      if (response is String) {
        newAccessToken = response;
      } else if (response is Map) {
        newAccessToken = response['access']?.toString() ??
            response['token']?.toString() ??
            response['accessToken']?.toString();
      }

      if (newAccessToken != null && newAccessToken.isNotEmpty) {
        _logger.i('Asynchronous token refresh succeeded on startup.');
        await _prefs.setString('token', newAccessToken);

        final decoded = JwtDecoder.decode(newAccessToken);
        final userModel = UserModel.fromJson(decoded);
        final resolvedRole = _resolveUserRole(decoded);
        final isCompletedFromCache =
            _prefs.getBool('enrollment_completed_${userModel.id}') ?? false;
        final updatedUser = userModel.copyWith(
          role: resolvedRole,
          isEnrollmentCompleted:
              userModel.isEnrollmentCompleted || isCompletedFromCache,
        );
        update(AuthState(user: updatedUser));
        if (updatedUser.isEnrollmentCompleted) {
          await fetchWalletInfo();
        }
        return true;
      } else {
        _logger.e('Asynchronous refresh succeeded but returned empty token.');
        await _prefs.remove('token');
        update(AuthState());
        return false;
      }
    } catch (e) {
      _logger.w('Asynchronous refresh failed on startup: $e. Clearing session.');
      await _prefs.remove('token');
      update(AuthState());
      return false;
    }
  }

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

  void clearSession() {
    _logger.i('Clearing session local state.');
    _prefs.remove('token');
    update(AuthState());
  }

  Future<void> fetchWalletInfo() async {
    final currentUser = state.user;
    if (currentUser == null || !currentUser.isEnrollmentCompleted) {
      if (state.wallet != null) {
        update(state.copyWith(clearWallet: true));
      }
      return;
    }

    try {
      final getWalletUseCase = _walletModule.get<GetWalletUseCase>();
      final wallet = await getWalletUseCase.call();
      update(state.copyWith(wallet: wallet));
    } catch (e) {
      _logger.e('Failed to fetch wallet info: $e');
    }
  }

  @override
  Future<void> destroy() async {
    module.dispose();
    _walletModule.dispose();
    return super.destroy();
  }
}

class _AuthInterceptor implements HttpClientInterceptor {
  final AuthStore _store;

  _AuthInterceptor(this._store);

  @override
  Future<void> onRequest(HttpClientRequest request) async {}

  @override
  Future<void> onError(HttpClientException exception) async {
    if (exception.statusCode == 401) {
      _store.clearSession();
    }
  }
}
