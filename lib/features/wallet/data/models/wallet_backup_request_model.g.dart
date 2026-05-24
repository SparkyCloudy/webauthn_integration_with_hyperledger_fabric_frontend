// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_backup_request_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WalletBackupRequestModel _$WalletBackupRequestModelFromJson(
  Map<String, dynamic> json,
) => WalletBackupRequestModel(
  credentialId: json['credential_id'] as String?,
  encPrivKey: json['enc_priv_key'] as String?,
  iv: json['iv'] as String?,
  cert: json['cert'] as String?,
);

Map<String, dynamic> _$WalletBackupRequestModelToJson(
  WalletBackupRequestModel instance,
) => <String, dynamic>{
  'credential_id': instance.credentialId,
  'enc_priv_key': instance.encPrivKey,
  'iv': instance.iv,
  'cert': instance.cert,
};
