import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/commit_status_entity.dart';

part 'commit_status_response.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class CommitStatusResponse extends CommitStatusEntity {
  CommitStatusResponse({
    required super.successful,
    required super.code,
    required super.blockNumber,
    required super.transactionId,
  });

  factory CommitStatusResponse.fromJson(Map<String, dynamic> json) =>
      _$CommitStatusResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CommitStatusResponseToJson(this);
}
