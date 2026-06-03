// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WalletModel _$WalletModelFromJson(Map<String, dynamic> json) => WalletModel(
  id: json['id'] as String,
  enrollmentId: json['enrollment_id'] as String,
  organizationId: json['organization_id'] as String,
  certificatePem: json['certificate_pem'] as String,
  encryptedPrivateKey: json['encrypted_private_key'] == null
      ? null
      : EncryptedData.fromJson(
          json['encrypted_private_key'] as Map<String, dynamic>,
        ),
  encryptedDek: json['encrypted_dek'] == null
      ? null
      : EncryptedData.fromJson(json['encrypted_dek'] as Map<String, dynamic>),
  webauthnCredentialId: json['webauthn_credential_id'] as String?,
);

Map<String, dynamic> _$WalletModelToJson(WalletModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'enrollment_id': instance.enrollmentId,
      'organization_id': instance.organizationId,
      'certificate_pem': instance.certificatePem,
      'encrypted_private_key': instance.encryptedPrivateKey?.toJson(),
      'encrypted_dek': instance.encryptedDek?.toJson(),
      'webauthn_credential_id': instance.webauthnCredentialId,
    };
