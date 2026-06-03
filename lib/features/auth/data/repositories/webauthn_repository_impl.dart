import '../../../../core/crypto/webauthn_service.dart' show WebAuthnService;
import '../../../../core/network/http_client_exception.dart'
    show HttpClientException;
import '../../domain/entities/webauthn_failure.dart';
import '../../domain/repositories/webauthn_repository.dart'
    show WebAuthnRepository;
import '../datasources/webauthn_remote_data_source.dart'
    show WebAuthnRemoteDataSource;
import '../models/auth_model.dart' show AuthenticationToken;

class WebAuthnRepositoryImpl implements WebAuthnRepository {
  final WebAuthnService _service;
  final WebAuthnRemoteDataSource _remote;

  WebAuthnRepositoryImpl(this._service, this._remote);

  @override
  bool isPasskeySupported() => _service.isSupported();

  @override
  Future<void> registerNewPasskey({required String label}) async {
    if (!_service.isSupported()) {
      throw const WebAuthnNotSupported('Browser does not support WebAuthn');
    }
    final options = await _fetch(() => _remote.fetchRegistrationOptions());
    final credential = await _service.createCredential(options);
    await _fetch(
      () =>
          _remote.finalizeRegistration(credential: credential, label: label),
    );
  }

  @override
  Future<AuthenticationToken> signInWithPasskey() async {
    if (!_service.isSupported()) {
      throw const WebAuthnNotSupported('Browser does not support WebAuthn');
    }
    final options = await _fetch(() => _remote.fetchAuthenticationOptions());
    final assertion = await _service.getCredential(options);
    return _fetch(() => _remote.finalizeAuthentication(assertion));
  }

  @override
  Future<Map<String, dynamic>> fetchAuthenticationOptions() async {
    if (!_service.isSupported()) {
      throw const WebAuthnNotSupported('Browser does not support WebAuthn');
    }
    return _fetch(() => _remote.fetchAuthenticationOptions());
  }

  // Wrap any HTTP-layer failure into a WebAuthnFailure so the store
  // sees a uniform error surface.
  Future<T> _fetch<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on HttpClientException catch (e) {
      final code = e.statusCode ?? 0;
      final message = e.message;
      if (code == 400 || code == 401) {
        final lowered = message.toLowerCase();
        if (lowered.contains('challenge') ||
            lowered.contains('expired') ||
            lowered.contains('options')) {
          throw WebAuthnChallengeExpired(message);
        }
      }
      throw WebAuthnBackendRejected(
        message,
        statusCode: e.statusCode,
        backendErrors: e.errors,
      );
    } on WebAuthnFailure {
      rethrow;
    } catch (e) {
      throw WebAuthnNetwork(e.toString());
    }
  }
}
