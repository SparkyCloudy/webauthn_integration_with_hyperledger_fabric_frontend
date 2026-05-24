import 'package:json_annotation/json_annotation.dart';

part 'enrollment_submit_request_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class EnrollmentSubmitRequestModel {
  final String enrollmentId;
  final String enrollmentSecret;

  EnrollmentSubmitRequestModel({
    required this.enrollmentId,
    required this.enrollmentSecret,
  });

  factory EnrollmentSubmitRequestModel.fromJson(Map<String, dynamic> json) =>
      _$EnrollmentSubmitRequestModelFromJson(json);

  Map<String, dynamic> toJson() => _$EnrollmentSubmitRequestModelToJson(this);
}
