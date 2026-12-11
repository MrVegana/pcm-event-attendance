import 'package:flutter/material.dart';

import 'models/attendance_model.dart';
import 'screens/admin_home_screen.dart';
import 'screens/attendance_detail_screen.dart';
import 'screens/attendance_form_screen.dart';
import 'screens/login_screen.dart';
import 'screens/officer_home_screen.dart';
import 'services/session_service.dart';
import 'widgets/status_badge.dart';

void main() => runApp(const PcmAttendanceApp());

/// Root widget aplikasi PCM Jakarta Attendance.
///
/// Named routes:
/// * `/`        -> [LoginScreen]
/// * `/admin`   -> [AdminHomeScreen] (khusus peran admin)
/// * `/officer` -> [OfficerHomeScreen] (khusus peran officer)
/// * `/form`    -> [AttendanceFormScreen] (arguments opsional)
/// * `/detail`  -> [AttendanceDetailScreen] (wajib arguments)
class PcmAttendanceApp extends StatelessWidget {
  const PcmAttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PCM Jakarta Attendance',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      initialRoute: '/',
      onGenerateRoute: _onGenerateRoute,
    );
  }

  /// Tema global Material Design 3 dengan palet resmi PCM Jakarta.
  ThemeData _buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.pcmBlue,
      tertiary: AppColors.pcmAmber,
      surface: AppColors.cardSurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.surface,
      appBarTheme: const AppBarThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.primary,
        selectedItemColor: Colors.white,
        unselectedItemColor: Color(0xFF9FB4D1),
        type: BottomNavigationBarType.fixed,
        elevation: 10,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        space: 1,
        thickness: 1,
      ),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: AppColors.ink, fontSize: 13.5),
        bodySmall: TextStyle(color: AppColors.muted, fontSize: 12),
      ),
    );
  }

  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const LoginScreen(),
        );

      case '/admin':
        if (!SessionService.isAdmin) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const LoginScreen(),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const AdminHomeScreen(),
        );

      case '/officer':
        if (!SessionService.isOfficer) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const LoginScreen(),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const OfficerHomeScreen(),
        );

      case '/form':
        final argument = settings.arguments;
        final attendance = argument is AttendanceModel ? argument : null;
        return MaterialPageRoute<AttendanceModel>(
          settings: settings,
          builder: (_) => AttendanceFormScreen(attendance: attendance),
        );

      case '/detail':
        final argument = settings.arguments;
        if (argument is! AttendanceModel) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _InvalidRouteScreen(),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => AttendanceDetailScreen(attendance: argument),
        );

      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const _InvalidRouteScreen(),
        );
    }
  }
}

/// Fallback sederhana untuk route yang tidak dikenal.
class _InvalidRouteScreen extends StatelessWidget {
  const _InvalidRouteScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Halaman Tidak Ditemukan')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.wrong_location_outlined,
                size: 46,
                color: AppColors.muted,
              ),
              const SizedBox(height: 12),
              const Text(
                'Halaman yang Anda tuju tidak tersedia.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context)
                        .pushNamedAndRemoveUntil('/', (route) => false),
                child: const Text('Kembali ke Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
