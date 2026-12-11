import '../models/auth_session.dart';

/// Menyimpan sesi login aktif selama aplikasi berjalan.
abstract final class SessionService {
  static AuthSession? _current;

  static AuthSession? get current => _current;

  static bool get isAdmin => _current?.role == UserRole.admin;

  static bool get isOfficer => _current?.role == UserRole.officer;

  static void save(AuthSession session) => _current = session;

  static void logout() => _current = null;
}
