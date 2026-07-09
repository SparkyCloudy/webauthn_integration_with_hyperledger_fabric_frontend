// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction_submit_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TransactionSubmitResponse _$TransactionSubmitResponseFromJson(
  Map<String, dynamic> json,
) => TransactionSubmitResponse(
  payload: json['payload'] as String,
  unsignedCommitBase64: json['unsigned_commit_base64'] as String,
  commitBytesForSigningBase64:
      json['commit_bytes_for_signing_base64'] as String,
  transactionId: json['transaction_id'] as String,
);

Map<String, dynamic> _$TransactionSubmitResponseToJson(
  TransactionSubmitResponse instance,
) => <String, dynamic>{
  'payload': instance.payload,
  'unsigned_commit_base64': instance.unsignedCommitBase64,
  'commit_bytes_for_signing_base64': instance.commitBytesForSigningBase64,
  'transaction_id': instance.transactionId,
};
