import 'package:json_annotation/json_annotation.dart';
import 'package:siakad_web/features/auth/data/models/enroll_request.dart' show EncryptedData;
import '../../domain/entities/wallet_entity.dart';

part 'wallet_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class WalletModel extends WalletEntity {
  WalletModel({
    required super.id,
    required super.enrollmentId,
    required super.organizationId,
    required super.certificatePem,
    super.encryptedPrivateKey,
    super.encryptedDek,
    super.webauthnCredentialId,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) =>
      _$WalletModelFromJson(json);

  Map<String, dynamic> toJson() => _$WalletModelToJson(this);
}
