import 'package:json_annotation/json_annotation.dart';

part 'commit_status_request.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class CommitStatusRequest {
  final String unsignedCommitBase64;
  final String signatureHex;

  CommitStatusRequest({
    required this.unsignedCommitBase64,
    required this.signatureHex,
  });

  factory CommitStatusRequest.fromJson(Map<String, dynamic> json) =>
      _$CommitStatusRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CommitStatusRequestToJson(this);
}
