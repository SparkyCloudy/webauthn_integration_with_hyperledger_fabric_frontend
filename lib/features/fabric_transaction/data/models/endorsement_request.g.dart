// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'endorsement_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EndorsementRequest _$EndorsementRequestFromJson(Map<String, dynamic> json) =>
    EndorsementRequest(
      unsignedProposalBase64: json['unsigned_proposal_base64'] as String,
      signatureHex: json['signature_hex'] as String,
    );

Map<String, dynamic> _$EndorsementRequestToJson(EndorsementRequest instance) =>
    <String, dynamic>{
      'unsigned_proposal_base64': instance.unsignedProposalBase64,
      'signature_hex': instance.signatureHex,
    };
