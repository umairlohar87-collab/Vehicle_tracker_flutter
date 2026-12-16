import '_json.dart';

class AppUser {
  final String id;
  final String name;
  final String email;
  final String phone;

  /// USER | ADMIN (backend may also use OWNER, MANAGER, VIEWER, DRIVER).
  final String role;

  /// PENDING | APPROVED | REJECTED
  final String approvalStatus;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.approvalStatus,
    required this.createdAt,
  });

  bool get isAdmin => role == 'ADMIN';

  factory AppUser.fromJson(Map<String, dynamic> m) => AppUser(
        id: m['id'] as String,
        name: (m['name'] as String?) ?? '',
        email: (m['email'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        role: (m['role'] as String?) ?? 'USER',
        approvalStatus: (m['approvalStatus'] as String?) ?? 'PENDING',
        createdAt: parseDate(m['createdAt']),
      );
}
