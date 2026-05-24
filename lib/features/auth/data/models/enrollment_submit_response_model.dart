import 'package:json_annotation/json_annotation.dart';

part 'enrollment_submit_response_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class EnrollmentSubmitResponseModel {
  final String? status;
  final bool? webauthnRequired;
  final String? challengeId;

  EnrollmentSubmitResponseModel({
    this.status,
    this.webauthnRequired,
    this.challengeId,
  });

  factory EnrollmentSubmitResponseModel.fromJson(Map<String, dynamic> json) =>
      _$EnrollmentSubmitResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$EnrollmentSubmitResponseModelToJson(this);
}
