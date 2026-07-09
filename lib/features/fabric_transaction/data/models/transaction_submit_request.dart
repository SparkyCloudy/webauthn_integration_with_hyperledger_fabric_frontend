import 'package:json_annotation/json_annotation.dart';

part 'transaction_submit_request.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class TransactionSubmitRequest {
  final String unsignedTransactionBase64;
  final String signatureHex;

  TransactionSubmitRequest({
    required this.unsignedTransactionBase64,
    required this.signatureHex,
  });

  factory TransactionSubmitRequest.fromJson(Map<String, dynamic> json) =>
      _$TransactionSubmitRequestFromJson(json);

  Map<String, dynamic> toJson() => _$TransactionSubmitRequestToJson(this);
}
