// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enrollment_submit_request_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EnrollmentSubmitRequestModel _$EnrollmentSubmitRequestModelFromJson(
  Map<String, dynamic> json,
) => EnrollmentSubmitRequestModel(
  enrollmentId: json['enrollment_id'] as String,
  enrollmentSecret: json['enrollment_secret'] as String,
);

Map<String, dynamic> _$EnrollmentSubmitRequestModelToJson(
  EnrollmentSubmitRequestModel instance,
) => <String, dynamic>{
  'enrollment_id': instance.enrollmentId,
  'enrollment_secret': instance.enrollmentSecret,
};
