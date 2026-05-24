class UserEntity {
  final String id;
  final String email;
  final String? displayName;
  final String? picture;
  final String role;
  final bool isEnrollmentCompleted;

  UserEntity({
    required this.id,
    required this.email,
    this.displayName,
    this.picture,
    this.role = 'student',
    this.isEnrollmentCompleted = false,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';
}
