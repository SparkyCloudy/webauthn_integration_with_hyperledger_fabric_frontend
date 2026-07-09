import 'package:json_annotation/json_annotation.dart';

part 'proposal_prep_request.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class ProposalPrepRequest {
  final String transactionName;
  final List<String> args;

  ProposalPrepRequest({
    required this.transactionName,
    required this.args,
  });

  factory ProposalPrepRequest.fromJson(Map<String, dynamic> json) =>
      _$ProposalPrepRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ProposalPrepRequestToJson(this);
}
