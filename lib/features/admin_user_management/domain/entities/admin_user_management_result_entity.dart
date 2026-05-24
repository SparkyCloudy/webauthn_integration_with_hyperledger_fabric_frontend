class UserProfileEntity {
  final String id;
  final String email;
  final String? displayName;
  final String? picture;
  final String role;

  const UserProfileEntity({
    required this.id,
    required this.email,
    this.displayName,
    this.picture,
    required this.role,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';
}

class AdminUserManagementResultEntity {
  final String? message;
  final UserProfileEntity data;

  const AdminUserManagementResultEntity({
    this.message,
    required this.data,
  });
}
