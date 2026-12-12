import 'package:flutter/material.dart';

/// ===========================================================================
/// PALET WARNA & TOKEN DESAIN
/// ===========================================================================
/// Dikumpulkan di satu tempat agar tampilan mudah diubah (live modification).
/// Palet mengikuti identitas resmi Public Campus Ministry Jakarta.
abstract final class AppColors {
  // Brand inti PCM Jakarta
  static const Color pcmNavy = Color(0xFF0D2149);
  static const Color pcmNavyDark = Color(0xFF081733);
  static const Color pcmBlue = Color(0xFF4A90E2);
  static const Color pcmBlueDeep = Color(0xFF2B6CB0);
  static const Color pcmAmber = Color(0xFFF59E0B);
  static const Color pcmIce = Color(0xFFF4F8FC);
  static const Color pcmPurple = Color(0xFF7A4F9F);
  static const Color pcmRed = Color(0xFFD63F4A);

  // Token turunan yang dipakai lintas widget
  static const Color ink = Color(0xFF0F1B33);
  static const Color border = Color(0xFFD7E3F2);
  static const Color primary = pcmNavy;
  static const Color primaryDark = pcmNavyDark;
  static const Color accent = pcmBlue;
  static const Color surface = pcmIce;
  static const Color cardSurface = Colors.white;
  static const Color muted = Color(0xFF5D6C85);
  static const Color danger = Color(0xFFB3261E);
  static const Color dangerBg = Color(0xFFFDECEA);

  // Status kehadiran
  static const Color hadir = Color(0xFF1B7F4B);
  static const Color hadirBg = Color(0xFFE3F5EA);
  static const Color menyusul = Color(0xFFC2650A);
  static const Color menyusulBg = Color(0xFFFFF0DA);
  static const Color izin = Color(0xFF1D5FA8);
  static const Color izinBg = Color(0xFFE4EFFC);
  static const Color netral = Color(0xFF5D6C85);
  static const Color netralBg = Color(0xFFEDF2F9);
}

/// Warna & ikon untuk setiap status kehadiran.
///
/// `Hadir` = hijau, `Menyusul` = oranye, `Izin` = biru,
/// `Belum Absen` = merah (khusus tampilan rekap event).
abstract final class StatusStyle {
  /// Warna teks/aksen untuk sebuah status.
  static Color foreground(String status) => switch (status) {
    'Hadir' => AppColors.hadir,
    'Menyusul' => AppColors.menyusul,
    'Izin' => AppColors.izin,
    'Belum Absen' => AppColors.danger,
    _ => AppColors.netral,
  };

  /// Warna latar badge untuk sebuah status.
  static Color background(String status) => switch (status) {
    'Hadir' => AppColors.hadirBg,
    'Menyusul' => AppColors.menyusulBg,
    'Izin' => AppColors.izinBg,
    'Belum Absen' => AppColors.dangerBg,
    _ => AppColors.netralBg,
  };

  /// Ikon pendamping status.
  static IconData icon(String status) => switch (status) {
    'Hadir' => Icons.check_circle_outline,
    'Menyusul' => Icons.schedule,
    'Izin' => Icons.info_outline,
    'Belum Absen' => Icons.person_off_outlined,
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
