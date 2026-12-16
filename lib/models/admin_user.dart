import '_json.dart';

/// A row of GET /api/admin/users.
class AdminUser {
  final String id;
  final String name;
  final String phone;
  final String role;
  final String approvalStatus;
  final DateTime createdAt;

  const AdminUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.approvalStatus,
    required this.createdAt,
  });

  AdminUser withStatus(String status) => AdminUser(
        id: id,
        name: name,
        phone: phone,
        role: role,
        approvalStatus: status,
        createdAt: createdAt,
      );

  factory AdminUser.fromJson(Map<String, dynamic> m) => AdminUser(
        id: m['id'] as String,
        name: (m['name'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? (m['email'] as String?) ?? '',
        role: (m['role'] as String?) ?? 'USER',
        approvalStatus: (m['approvalStatus'] as String?) ?? 'PENDING',
        createdAt: parseDate(m['createdAt']),
      );
}
