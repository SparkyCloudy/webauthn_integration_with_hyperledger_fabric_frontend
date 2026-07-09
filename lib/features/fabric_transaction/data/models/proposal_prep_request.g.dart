// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'proposal_prep_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProposalPrepRequest _$ProposalPrepRequestFromJson(Map<String, dynamic> json) =>
    ProposalPrepRequest(
      transactionName: json['transaction_name'] as String,
      args: (json['args'] as List<dynamic>).map((e) => e as String).toList(),
    );

Map<String, dynamic> _$ProposalPrepRequestToJson(
  ProposalPrepRequest instance,
) => <String, dynamic>{
  'transaction_name': instance.transactionName,
  'args': instance.args,
};
