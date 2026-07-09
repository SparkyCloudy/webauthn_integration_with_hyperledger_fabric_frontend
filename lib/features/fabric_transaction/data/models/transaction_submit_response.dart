import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/transaction_submit_result_entity.dart';

part 'transaction_submit_response.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class TransactionSubmitResponse extends TransactionSubmitResultEntity {
  TransactionSubmitResponse({
    required super.payload,
    required super.unsignedCommitBase64,
    required super.commitBytesForSigningBase64,
    required super.transactionId,
  });

  factory TransactionSubmitResponse.fromJson(Map<String, dynamic> json) =>
      _$TransactionSubmitResponseFromJson(json);

  Map<String, dynamic> toJson() => _$TransactionSubmitResponseToJson(this);
}
