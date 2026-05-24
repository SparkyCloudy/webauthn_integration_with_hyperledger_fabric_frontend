// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_user_management_result_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserProfileModel _$UserProfileModelFromJson(Map<String, dynamic> json) =>
    UserProfileModel(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['display_name'] as String?,
      picture: json['picture'] as String?,
      role: json['role'] as String? ?? 'student',
    );

AdminUserManagementResultModel _$AdminUserManagementResultModelFromJson(
  Map<String, dynamic> json,
) => AdminUserManagementResultModel(
  message: json['message'] as String?,
  data: UserProfileModel.fromJson(json['data'] as Map<String, dynamic>),
);
