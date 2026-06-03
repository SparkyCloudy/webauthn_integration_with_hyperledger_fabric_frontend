import 'package:siakad_web/core/crypto/webauthn_service.dart' show WebAuthnService;
import '../../data/models/auth_model.dart' show AuthenticationToken;
import '../entities/passkey_summary.dart' show PasskeySummary;
import '../repositories/passkey_repository.dart' show PasskeyRepository;
import '../repositories/webauthn_repository.dart' show WebAuthnRepository;

class IsPasskeySupportedUseCase {
  final WebAuthnRepository repository;
  IsPasskeySupportedUseCase(this.repository);
  bool call() => repository.isPasskeySupported();
}

class RegisterPasskeyUseCase {
  final WebAuthnRepository repository;
  RegisterPasskeyUseCase(this.repository);
  Future<void> call({required String label}) =>
      repository.registerNewPasskey(label: label);
}

class SignInWithPasskeyUseCase {
  final WebAuthnRepository repository;
  SignInWithPasskeyUseCase(this.repository);
  Future<AuthenticationToken> call() => repository.signInWithPasskey();
}

class ListPasskeysUseCase {
  final PasskeyRepository repository;
  ListPasskeysUseCase(this.repository);
  Future<List<PasskeySummary>> call() => repository.list();
}

class DeletePasskeyUseCase {
  final PasskeyRepository repository;
  DeletePasskeyUseCase(this.repository);
  Future<void> call(String credentialId) => repository.delete(credentialId);
}

class RenamePasskeyUseCase {
  final PasskeyRepository repository;
  RenamePasskeyUseCase(this.repository);
  Future<void> call(String credentialId, String newLabel) =>
      repository.rename(credentialId, newLabel);
}

class GetWebAuthnAuthenticationOptionsUseCase {
  final WebAuthnRepository repository;
  GetWebAuthnAuthenticationOptionsUseCase(this.repository);
  Future<Map<String, dynamic>> call() => repository.fetchAuthenticationOptions();
}

class GenerateEnrollmentKeysUseCase {
  final WebAuthnService service;
  GenerateEnrollmentKeysUseCase(this.service);
  Future<Map<String, dynamic>> call(String commonName) =>
      service.generateEnrollmentKeysAndCsr(commonName);
}

class DerivePrfKeyAndEncryptDekUseCase {
  final WebAuthnService service;
  DerivePrfKeyAndEncryptDekUseCase(this.service);
  Future<Map<String, dynamic>> call({
    required Map<String, dynamic> authOptions,
    required String dekHex,
  }) =>
      service.derivePrfKeyAndEncryptDek(
        authOptions: authOptions,
        dekHex: dekHex,
      );
}

