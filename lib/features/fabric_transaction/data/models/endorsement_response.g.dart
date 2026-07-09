// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'endorsement_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EndorsementResponse _$EndorsementResponseFromJson(Map<String, dynamic> json) =>
    EndorsementResponse(
      unsignedTransactionBase64: json['unsigned_transaction_base64'] as String,
      transactionBytesForSigningBase64:
          json['transaction_bytes_for_signing_base64'] as String,
      digestHex: json['digest_hex'] as String,
      transactionId: json['transaction_id'] as String,
    );

Map<String, dynamic> _$EndorsementResponseToJson(
  EndorsementResponse instance,
) => <String, dynamic>{
  'unsigned_transaction_base64': instance.unsignedTransactionBase64,
  'transaction_bytes_for_signing_base64':
      instance.transactionBytesForSigningBase64,
  'digest_hex': instance.digestHex,
  'transaction_id': instance.transactionId,
};
