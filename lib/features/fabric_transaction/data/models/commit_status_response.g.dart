// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'commit_status_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CommitStatusResponse _$CommitStatusResponseFromJson(
  Map<String, dynamic> json,
) => CommitStatusResponse(
  successful: json['successful'] as bool,
  code: json['code'] as String,
  blockNumber: (json['block_number'] as num).toInt(),
  transactionId: json['transaction_id'] as String,
);

Map<String, dynamic> _$CommitStatusResponseToJson(
  CommitStatusResponse instance,
) => <String, dynamic>{
  'successful': instance.successful,
  'code': instance.code,
  'block_number': instance.blockNumber,
  'transaction_id': instance.transactionId,
};
