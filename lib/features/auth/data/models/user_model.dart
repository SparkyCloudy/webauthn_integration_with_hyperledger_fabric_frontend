import 'package:json_annotation/json_annotation.dart';

import '../../domain/entities/user_entity.dart' show UserEntity;

part 'user_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class UserModel extends UserEntity {
  UserModel({
    @JsonKey(name: 'sub') required super.id,
    required super.email,
    super.displayName,
    super.picture,
    @JsonKey(
      name: 'role',
      fromJson: _roleFromJson,
      toJson: _roleToJson,
      defaultValue: 'student',
    )
    super.role,
    @JsonKey(name: 'is_enrollment_completed', defaultValue: false)
    super.isEnrollmentCompleted,
    @JsonKey(name: 'is_passkey_registered', defaultValue: false)
    super.isPasskeyRegistered,
  });

  static String _roleFromJson(Object? rawRole) {
    if (rawRole is String && rawRole.trim().isNotEmpty) {
      return rawRole.trim().toLowerCase();
    }
    if (rawRole is List && rawRole.isNotEmpty) {
      final firstRole = rawRole.first.toString().trim().toLowerCase();
      if (firstRole.isNotEmpty) {
        return firstRole;
      }
    }
    return 'student';
  }

  static String _roleToJson(String role) => role;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);

  Map<String, dynamic> toJson() => _$UserModelToJson(this);

  UserModel copyWith({
    String? id,
    String? email,
    String? displayName,
    String? picture,
    String? role,
    bool? isEnrollmentCompleted,
    bool? isPasskeyRegistered,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      picture: picture ?? this.picture,
      role: role ?? this.role,
      isEnrollmentCompleted:
          isEnrollmentCompleted ?? this.isEnrollmentCompleted,
      isPasskeyRegistered: isPasskeyRegistered ?? this.isPasskeyRegistered,
    );
  }
}
