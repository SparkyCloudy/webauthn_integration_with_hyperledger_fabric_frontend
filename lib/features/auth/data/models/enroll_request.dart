import 'package:json_annotation/json_annotation.dart';

part 'enroll_request.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class EncryptedData {
  final String ciphertext;
  final String iv;
  final String tag;

  EncryptedData({
    required this.ciphertext,
    required this.iv,
    required this.tag,
  });

  factory EncryptedData.fromJson(Map<String, dynamic> json) =>
      _$EncryptedDataFromJson(json);

  Map<String, dynamic> toJson() => _$EncryptedDataToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class EnrollRequest {
  final String enrollmentId;
  final String enrollmentSecret;
  final String publicKeyPem;
  final String certificateSigningRequest;
  final EncryptedData encryptedPrivateKey;
  final EncryptedData encryptedDek;
  final String webauthnCredentialId;

  EnrollRequest({
    required this.enrollmentId,
    required this.enrollmentSecret,
    required this.publicKeyPem,
    required this.certificateSigningRequest,
    required this.encryptedPrivateKey,
    required this.encryptedDek,
    required this.webauthnCredentialId,
  });

  factory EnrollRequest.fromJson(Map<String, dynamic> json) =>
      _$EnrollRequestFromJson(json);

  Map<String, dynamic> toJson() => _$EnrollRequestToJson(this);
}
