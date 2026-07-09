// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'proposal_prep_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProposalPrepResponse _$ProposalPrepResponseFromJson(
  Map<String, dynamic> json,
) => ProposalPrepResponse(
  unsignedProposalBase64: json['unsigned_proposal_base64'] as String,
  proposalBytesForSigningBase64:
      json['proposal_bytes_for_signing_base64'] as String,
  digestHex: json['digest_hex'] as String,
);

Map<String, dynamic> _$ProposalPrepResponseToJson(
  ProposalPrepResponse instance,
) => <String, dynamic>{
  'unsigned_proposal_base64': instance.unsignedProposalBase64,
  'proposal_bytes_for_signing_base64': instance.proposalBytesForSigningBase64,
  'digest_hex': instance.digestHex,
};
