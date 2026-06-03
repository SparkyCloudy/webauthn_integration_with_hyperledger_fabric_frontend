import '../../data/models/auth_model.dart' show AuthenticationToken;

abstract class WebAuthnRepository {
  bool isPasskeySupported();
  Future<void> registerNewPasskey({required String label});
  Future<AuthenticationToken> signInWithPasskey();
  Future<Map<String, dynamic>> fetchAuthenticationOptions();
}
