import 'officer_model.dart';

/// Peran pengguna aplikasi.
enum UserRole {
  admin,
  officer;

  static UserRole? fromApi(String? value) => switch (value) {
    'admin' => UserRole.admin,
    'officer' => UserRole.officer,
    _ => null,
  };

  String get apiValue => name;

  String get label => switch (this) {
    UserRole.admin => 'Admin BPH',
    UserRole.officer => 'Officer',
  };
}

/// Sesi login aktif selama aplikasi berjalan.
class AuthSession {
  final UserRole role;
  final OfficerModel? officer;

  const AuthSession({required this.role, this.officer});

  bool get isAdmin => role == UserRole.admin;
  bool get isOfficer => role == UserRole.officer;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final role = UserRole.fromApi(json['role'] as String?);
    if (role == null) {
      throw const FormatException('Peran dari server tidak dikenali.');
    }

    final officerJson = json['officer'];
    return AuthSession(
      role: role,
      officer: officerJson is Map<String, dynamic>
          ? OfficerModel.fromJson(officerJson)
          : null,
    );
  }
}
