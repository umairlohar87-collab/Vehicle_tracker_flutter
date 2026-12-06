/// Organization metadata returned inside `/api/v1/me`.
class OrgSummary {
  final String id;
  final String name;
  final String slug;
  final String timezone;

  const OrgSummary({
    required this.id,
    required this.name,
    required this.slug,
    required this.timezone,
  });

  factory OrgSummary.fromJson(Map<String, dynamic> json) {
    return OrgSummary(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      timezone: json['timezone'] as String? ?? 'UTC',
    );
  }
}

/// Authenticated user profile returned by `/api/v1/me`.
class UserProfile {
  final String id;
  final String? name;
  final String email;
  final String? image;
  final String role;
  final bool twoFactorEnabled;
  final OrgSummary org;

  const UserProfile({
    required this.id,
    this.name,
    required this.email,
    this.image,
    required this.role,
    required this.twoFactorEnabled,
    required this.org,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      name: json['name'] as String?,
      email: json['email'] as String? ?? '',
      image: json['image'] as String?,
      role: json['role'] as String? ?? 'VIEWER',
      twoFactorEnabled: json['twoFactorEnabled'] as bool? ?? false,
      org: OrgSummary.fromJson((json['org'] as Map<String, dynamic>?) ?? const {}),
    );
  }

  String get displayName => (name != null && name!.trim().isNotEmpty) ? name! : email;
}

/// Response from `POST /api/v1/auth/login` or `POST /api/v1/auth/register`.
class AuthResponse {
  final String? token;
  final String? expiresAt;
  final bool requiresTwoFactor;
  final String? tempToken;

  const AuthResponse({
    this.token,
    this.expiresAt,
    this.requiresTwoFactor = false,
    this.tempToken,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: json['token'] as String?,
      expiresAt: json['expiresAt'] as String?,
      requiresTwoFactor:
          (json['requiresTwoFactor'] as bool?) ??
          (json['twoFactorRequired'] as bool?) ??
          false,
      tempToken: json['tempToken'] as String?,
    );
  }
}

/// Response from `GET /api/v1/me`.
class MeResponse {
  final UserProfile user;
  final Set<String> permissions;

  const MeResponse({
    required this.user,
    required this.permissions,
  });

  factory MeResponse.fromJson(Map<String, dynamic> json) {
    final rawPerms = (json['permissions'] as List<dynamic>?) ?? const [];
    return MeResponse(
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
      permissions: rawPerms.map((e) => e.toString()).toSet(),
    );
  }
}
