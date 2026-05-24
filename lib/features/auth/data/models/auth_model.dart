import 'package:json_annotation/json_annotation.dart';

part 'auth_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class AuthenticationToken {
  final String access;

  AuthenticationToken({required this.access});

  factory AuthenticationToken.fromJson(Map<String, dynamic> json) =>
      _$AuthenticationTokenFromJson(json);

  Map<String, dynamic> toJson() => _$AuthenticationTokenToJson(this);

  AuthenticationToken copyWith({String? access}) {
    return AuthenticationToken(access: access ?? this.access);
  }
}
