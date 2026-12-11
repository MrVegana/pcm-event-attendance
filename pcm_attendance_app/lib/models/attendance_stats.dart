import 'attendance_model.dart';

/// Ringkasan statistik kehadiran dari sekumpulan catatan.
class AttendanceStats {
  final int total;
  final int hadir;
  final int menyusul;
  final int izin;

  const AttendanceStats({
    this.total = 0,
    this.hadir = 0,
    this.menyusul = 0,
    this.izin = 0,
  });

  factory AttendanceStats.fromList(Iterable<AttendanceModel> items) {
    var total = 0;
    var hadir = 0;
    var menyusul = 0;
    var izin = 0;

    for (final item in items) {
      total++;
      switch (item.status) {
        case 'Hadir':
          hadir++;
        case 'Menyusul':
          menyusul++;
        case 'Izin':
          izin++;
      }
    }

    return AttendanceStats(
      total: total,
      hadir: hadir,
      menyusul: menyusul,
      izin: izin,
    );
  }

  /// Persentase kehadiran (Hadir / total), 0 jika belum ada data.
  double get percentage => total == 0 ? 0 : (hadir / total) * 100;

  int get percentageRounded => percentage.round();

  /// Layak sertifikat jika kehadiran minimal [kCertificateThreshold] persen.
  bool get eligibleForCertificate =>
      total > 0 && percentage >= kCertificateThreshold;
}
