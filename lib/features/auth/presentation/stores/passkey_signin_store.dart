import 'package:flutter_triple/flutter_triple.dart' show Store;
import 'package:jwt_decoder/jwt_decoder.dart' show JwtDecoder;
import 'package:logger/logger.dart' show Logger;

import '../../data/models/user_model.dart' show UserModel;
import '../../domain/entities/webauthn_failure.dart';
import '../../domain/usecases/auth_usecases.dart'
    show
        CacheAccessTokenUseCase,
        IsEnrollmentCompletedUseCase;
import '../../domain/usecases/passkey_usecases.dart'
    show IsPasskeySupportedUseCase, SignInWithPasskeyUseCase;
import 'auth_store.dart' show AuthStore;
import 'auth_state.dart' show AuthState;

class PasskeySignInState {
  final bool authenticated;
  const PasskeySignInState({this.authenticated = false});
}

class PasskeySignInStore extends Store<PasskeySignInState> {
  final Logger _logger;
  final SignInWithPasskeyUseCase _signIn;
  final IsPasskeySupportedUseCase _isSupported;
  final CacheAccessTokenUseCase _cacheToken;
  final IsEnrollmentCompletedUseCase _isEnrollmentCompleted;
  final AuthStore _authStore;

  PasskeySignInStore(
    this._logger,
    this._signIn,
    this._isSupported,
    this._cacheToken,
    this._isEnrollmentCompleted,
    this._authStore,
  ) : super(const PasskeySignInState());

  bool get isSupported => _isSupported();

  Future<bool> signIn() async {
    if (!isSupported) {
      setError(const WebAuthnNotSupported('Browser unsupported'));
      return false;
    }
    setLoading(true);
    try {
      final token = await _signIn();
      final payload = JwtDecoder.decode(token.access);
      final userModel = UserModel.fromJson(payload);
      final resolved = userModel.copyWith(
        isEnrollmentCompleted:
            userModel.isEnrollmentCompleted ||
            _isEnrollmentCompleted(userModel.id),
      );
      await _cacheToken(token);
      // Push the new auth state into the global AuthStore so middleware
      // redirects fire identically to the Google flow.
      _authStore.update(AuthState(user: resolved));
      update(const PasskeySignInState(authenticated: true));
      _logger.i('Passkey sign-in succeeded for ${resolved.email}');
      return true;
    } on WebAuthnFailure catch (e) {
      _logger.w('Passkey sign-in failed: $e');
      setError(e);
      return false;
    } catch (e) {
      _logger.e('Unexpected passkey sign-in error: $e');
      setError(WebAuthnUnknown(e.toString()));
      return false;
    } finally {
      setLoading(false);
    }
  }
}
