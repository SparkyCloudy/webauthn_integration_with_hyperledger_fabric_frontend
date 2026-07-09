import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/endorsement_response_entity.dart';

part 'endorsement_response.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class EndorsementResponse extends EndorsementResponseEntity {
  EndorsementResponse({
    required super.unsignedTransactionBase64,
    required super.transactionBytesForSigningBase64,
    required super.digestHex,
    required super.transactionId,
  });

  factory EndorsementResponse.fromJson(Map<String, dynamic> json) =>
      _$EndorsementResponseFromJson(json);

  Map<String, dynamic> toJson() => _$EndorsementResponseToJson(this);
}
