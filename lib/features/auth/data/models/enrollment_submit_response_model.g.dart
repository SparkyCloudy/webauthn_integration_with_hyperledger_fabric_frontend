// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enrollment_submit_response_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EnrollmentSubmitResponseModel _$EnrollmentSubmitResponseModelFromJson(
  Map<String, dynamic> json,
) => EnrollmentSubmitResponseModel(
  status: json['status'] as String?,
  webauthnRequired: json['webauthn_required'] as bool?,
  challengeId: json['challenge_id'] as String?,
);

Map<String, dynamic> _$EnrollmentSubmitResponseModelToJson(
  EnrollmentSubmitResponseModel instance,
) => <String, dynamic>{
  'status': instance.status,
  'webauthn_required': instance.webauthnRequired,
  'challenge_id': instance.challengeId,
};
