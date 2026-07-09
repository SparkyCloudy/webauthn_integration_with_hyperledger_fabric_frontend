import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/proposal_prep_response_entity.dart';

part 'proposal_prep_response.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class ProposalPrepResponse extends ProposalPrepResponseEntity {
  ProposalPrepResponse({
    required super.unsignedProposalBase64,
    required super.proposalBytesForSigningBase64,
    required super.digestHex,
  });

  factory ProposalPrepResponse.fromJson(Map<String, dynamic> json) =>
      _$ProposalPrepResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ProposalPrepResponseToJson(this);
}
