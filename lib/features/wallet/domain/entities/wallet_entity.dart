import 'package:siakad_web/features/auth/data/models/enroll_request.dart' show EncryptedData;

class WalletEntity {
  final String id;
  final String enrollmentId;
  final String organizationId;
  final String certificatePem;
  final EncryptedData? encryptedPrivateKey;
  final EncryptedData? encryptedDek;
  final String? webauthnCredentialId;

  WalletEntity({
    required this.id,
    required this.enrollmentId,
    required this.organizationId,
    required this.certificatePem,
    this.encryptedPrivateKey,
    this.encryptedDek,
    this.webauthnCredentialId,
  });
}
