// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserModel _$UserModelFromJson(Map<String, dynamic> json) => UserModel(
  id: json['sub'] as String,
  email: json['email'] as String,
  displayName: json['display_name'] as String?,
  picture: json['picture'] as String?,
  role: json['role'] as String? ?? 'student',
  isEnrollmentCompleted: json['is_enrollment_completed'] as bool? ?? false,
  isPasskeyRegistered: json['is_passkey_registered'] as bool? ?? false,
);

Map<String, dynamic> _$UserModelToJson(UserModel instance) => <String, dynamic>{
  'sub': instance.id,
  'email': instance.email,
  'display_name': instance.displayName,
  'picture': instance.picture,
  'role': instance.role,
  'is_enrollment_completed': instance.isEnrollmentCompleted,
  'is_passkey_registered': instance.isPasskeyRegistered,
};
