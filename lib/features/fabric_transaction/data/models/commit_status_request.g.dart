// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'commit_status_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CommitStatusRequest _$CommitStatusRequestFromJson(Map<String, dynamic> json) =>
    CommitStatusRequest(
      unsignedCommitBase64: json['unsigned_commit_base64'] as String,
      signatureHex: json['signature_hex'] as String,
    );

Map<String, dynamic> _$CommitStatusRequestToJson(
  CommitStatusRequest instance,
) => <String, dynamic>{
  'unsigned_commit_base64': instance.unsignedCommitBase64,
  'signature_hex': instance.signatureHex,
};
