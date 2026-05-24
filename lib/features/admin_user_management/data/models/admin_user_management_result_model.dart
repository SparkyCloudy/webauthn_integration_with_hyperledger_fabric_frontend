import 'package:json_annotation/json_annotation.dart'
    show JsonKey, JsonSerializable, FieldRename;

import '../../domain/entities/admin_user_management_result_entity.dart'
    show AdminUserManagementResultEntity, UserProfileEntity;

part 'admin_user_management_result_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class UserProfileModel extends UserProfileEntity {
  const UserProfileModel({
    @JsonKey(defaultValue: '') required super.id,
    @JsonKey(defaultValue: '') required super.email,
    super.displayName,
    super.picture,
    @JsonKey(defaultValue: 'student') required super.role,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) =>
      _$UserProfileModelFromJson(json);
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class AdminUserManagementResultModel extends AdminUserManagementResultEntity {
  const AdminUserManagementResultModel({
    super.message,
    required UserProfileModel super.data,
  });

  factory AdminUserManagementResultModel.fromJson(Map<String, dynamic> json) =>
      _$AdminUserManagementResultModelFromJson(json);
}
