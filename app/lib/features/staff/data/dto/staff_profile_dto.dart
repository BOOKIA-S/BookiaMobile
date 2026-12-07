/// Body of `GET /auth/me`: `{ user: { name, role, store_id, ... } }`.
class StaffProfileDto {
  const StaffProfileDto({
    required this.name,
    required this.role,
    required this.mustChangePassword,
    this.storeId,
    this.email = '',
  });

  /// Factory (PAT-05). Throws [FormatException] without a usable `user`.
  factory StaffProfileDto.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    if (user is! Map<String, dynamic>) {
      throw const FormatException('Invalid profile');
    }
    // The seed creates the admin without a name; the screen falls back to
    // the e-mail instead of failing.
    final name = user['name'] is String ? user['name'] as String : '';
    final role = user['role'];
    if (role is! String || role.isEmpty) {
      throw const FormatException('Invalid profile');
    }
    final storeId = user['store_id'];
    return StaffProfileDto(
      name: name,
      email: user['email'] as String? ?? '',
      role: role,
      storeId: storeId is String && storeId.isNotEmpty ? storeId : null,
      mustChangePassword: user['must_change_password'] == true,
    );
  }

  final String name;
  final String email;
  final String role;
  final String? storeId;
  final bool mustChangePassword;
}
