import 'package:json_annotation/json_annotation.dart';

part 'wallet_backup_request_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class WalletBackupRequestModel {
  final String? credentialId;
  final String? encPrivKey;
  final String? iv;
  final String? cert;

  WalletBackupRequestModel({
    this.credentialId,
    this.encPrivKey,
    this.iv,
    this.cert,
  });

  factory WalletBackupRequestModel.fromJson(Map<String, dynamic> json) =>
      _$WalletBackupRequestModelFromJson(json);

  Map<String, dynamic> toJson() => _$WalletBackupRequestModelToJson(this);
}
