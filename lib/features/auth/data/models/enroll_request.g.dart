// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enroll_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EncryptedData _$EncryptedDataFromJson(Map<String, dynamic> json) =>
    EncryptedData(
      ciphertext: json['ciphertext'] as String,
      iv: json['iv'] as String,
      tag: json['tag'] as String,
    );

Map<String, dynamic> _$EncryptedDataToJson(EncryptedData instance) =>
    <String, dynamic>{
      'ciphertext': instance.ciphertext,
      'iv': instance.iv,
      'tag': instance.tag,
    };

EnrollRequest _$EnrollRequestFromJson(Map<String, dynamic> json) =>
    EnrollRequest(
      enrollmentId: json['enrollment_id'] as String,
      enrollmentSecret: json['enrollment_secret'] as String,
      publicKeyPem: json['public_key_pem'] as String,
      certificateSigningRequest: json['certificate_signing_request'] as String,
      encryptedPrivateKey: EncryptedData.fromJson(
        json['encrypted_private_key'] as Map<String, dynamic>,
      ),
      encryptedDek: EncryptedData.fromJson(
        json['encrypted_dek'] as Map<String, dynamic>,
      ),
      webauthnCredentialId: json['webauthn_credential_id'] as String,
    );

Map<String, dynamic> _$EnrollRequestToJson(EnrollRequest instance) =>
    <String, dynamic>{
      'enrollment_id': instance.enrollmentId,
      'enrollment_secret': instance.enrollmentSecret,
      'public_key_pem': instance.publicKeyPem,
      'certificate_signing_request': instance.certificateSigningRequest,
      'encrypted_private_key': instance.encryptedPrivateKey.toJson(),
      'encrypted_dek': instance.encryptedDek.toJson(),
      'webauthn_credential_id': instance.webauthnCredentialId,
    };
