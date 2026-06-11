enum UserRole {
  exhibitor,
  organizer,
  admin,
}

class AppUser {
  final String uid;
  final String email;
  final UserRole role;
  final String? username;
  final DateTime? birthday;
  final String? phone;

  AppUser({
    required this.uid,
    required this.email,
    required this.role,
    this.username,
    this.birthday,
    this.phone,
  });

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'role': role.name,
      'username': username,
      'birthday': birthday?.toIso8601String(),
      'phone': phone,
    };
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      email: map['email'] ?? '',
      role: UserRole.values.firstWhere(
            (e) => e.name == map['role'],
        orElse: () => UserRole.exhibitor,
      ),
      username: map['username'],
      birthday: map['birthday'] != null ? DateTime.parse(map['birthday']) : null,
      phone: map['phone'],
    );
  }
}