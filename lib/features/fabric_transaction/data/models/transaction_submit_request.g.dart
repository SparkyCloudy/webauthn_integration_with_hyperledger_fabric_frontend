// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction_submit_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TransactionSubmitRequest _$TransactionSubmitRequestFromJson(
  Map<String, dynamic> json,
) => TransactionSubmitRequest(
  unsignedTransactionBase64: json['unsigned_transaction_base64'] as String,
  signatureHex: json['signature_hex'] as String,
);

Map<String, dynamic> _$TransactionSubmitRequestToJson(
  TransactionSubmitRequest instance,
) => <String, dynamic>{
  'unsigned_transaction_base64': instance.unsignedTransactionBase64,
  'signature_hex': instance.signatureHex,
};
