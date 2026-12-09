import 'package:flutter/material.dart';

/// ===========================================================================
/// PALET WARNA & TOKEN DESAIN
/// ===========================================================================
/// Dikumpulkan di satu tempat agar tampilan mudah diubah (live modification).
abstract final class AppColors {
  static const Color ink = Color(0xFF11161F);
  static const Color border = Colors.black87;
  static const Color primary = Color(0xFF1B3A6B);
  static const Color primaryDark = Color(0xFF0F2547);
  static const Color accent = Color(0xFFE4A11B);
  static const Color surface = Color(0xFFF5F7FB);
  static const Color cardSurface = Colors.white;
  static const Color muted = Color(0xFF5B6577);
  static const Color danger = Color(0xFFB3261E);
  static const Color dangerBg = Color(0xFFFDECEA);

  // Status kehadiran
  static const Color hadir = Color(0xFF1B7F4B);
  static const Color hadirBg = Color(0xFFE3F5EA);
  static const Color terlambat = Color(0xFFC2650A);
  static const Color terlambatBg = Color(0xFFFFF0DA);
  static const Color izin = Color(0xFF1D5FA8);
  static const Color izinBg = Color(0xFFE4EFFC);
  static const Color netral = Color(0xFF5B6577);
  static const Color netralBg = Color(0xFFEDEFF4);
}

/// Warna & ikon untuk setiap status kehadiran.
///
/// `Hadir` = hijau, `Terlambat` = oranye, `Izin` = biru.
abstract final class StatusStyle {
  /// Warna teks/aksen untuk sebuah status.
  static Color foreground(String status) => switch (status) {
    'Hadir' => AppColors.hadir,
    'Terlambat' => AppColors.terlambat,
    'Izin' => AppColors.izin,
    _ => AppColors.netral,
  };

  /// Warna latar badge untuk sebuah status.
  static Color background(String status) => switch (status) {
    'Hadir' => AppColors.hadirBg,
    'Terlambat' => AppColors.terlambatBg,
    'Izin' => AppColors.izinBg,
    _ => AppColors.netralBg,
  };

  /// Ikon pendamping status.
  static IconData icon(String status) => switch (status) {
    'Hadir' => Icons.check_circle_outline,
    'Terlambat' => Icons.schedule,
    'Izin' => Icons.info_outline,
    _ => Icons.help_outline,
  };
}

/// Border tipis tegas yang dipakai seluruh kartu & field.
const BorderSide kTegasBorder = BorderSide(color: AppColors.border, width: 1.2);

/// Radius sudut standar kartu.
const BorderRadius kCardRadius = BorderRadius.all(Radius.circular(16));

/// ===========================================================================
/// WIDGET BADGE STATUS
/// ===========================================================================
/// Badge kecil berwarna untuk menandai status kehadiran peserta.
class StatusBadge extends StatelessWidget {
  final String status;
  final bool compact;

  const StatusBadge({super.key, required this.status, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final foreground = StatusStyle.foreground(status);
    final background = StatusStyle.background(status);
    final icon = StatusStyle.icon(status);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: foreground.withValues(alpha: 0.55), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: compact ? 13 : 15, color: foreground),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              color: foreground,
              fontSize: compact ? 11 : 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
