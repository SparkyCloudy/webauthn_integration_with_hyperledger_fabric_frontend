import 'package:json_annotation/json_annotation.dart';

part 'endorsement_request.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class EndorsementRequest {
  final String unsignedProposalBase64;
  final String signatureHex;

  EndorsementRequest({
    required this.unsignedProposalBase64,
    required this.signatureHex,
  });

  factory EndorsementRequest.fromJson(Map<String, dynamic> json) =>
      _$EndorsementRequestFromJson(json);

  Map<String, dynamic> toJson() => _$EndorsementRequestToJson(this);
}
