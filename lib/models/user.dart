class AppUser {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String passwordHash;
  final String salt;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.passwordHash,
    required this.salt,
    required this.createdAt,
  });

  factory AppUser.fromMap(Map<String, Object?> m) => AppUser(
        id: m['id'] as int,
        name: m['name'] as String,
        email: m['email'] as String,
        phone: (m['phone'] as String?) ?? '',
        passwordHash: m['password_hash'] as String,
        salt: m['salt'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      );
}
