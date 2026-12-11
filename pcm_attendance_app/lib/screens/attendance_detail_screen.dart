import 'package:flutter/material.dart';

import '../models/attendance_model.dart';
import '../services/api_service.dart';
import '../widgets/status_badge.dart';

/// Layar detail satu peserta kehadiran.
///
/// Menampilkan seluruh field data, termasuk catatan dan foto bukti kehadiran.
/// Dari sini pengguna bisa:
/// * **Edit**  -> membuka form mode edit (`PUT`).
/// * **Hapus** -> memunculkan `AlertDialog` konfirmasi, lalu `DELETE`.
///
/// Nilai `true` dikembalikan ke layar pemanggil jika ada perubahan data
/// (edit berhasil atau data terhapus) supaya daftar di Home ikut refresh.
class AttendanceDetailScreen extends StatefulWidget {
  final AttendanceModel attendance;

  /// Opsional: dipakai untuk menyuntikkan service tiruan saat pengujian.
  final ApiService? apiService;

  const AttendanceDetailScreen({
    super.key,
    required this.attendance,
    this.apiService,
  });

  @override
  State<AttendanceDetailScreen> createState() => _AttendanceDetailScreenState();
}

class _AttendanceDetailScreenState extends State<AttendanceDetailScreen> {
  late final ApiService _apiService = widget.apiService ?? ApiService();

  late AttendanceModel _attendance;
  bool _isDeleting = false;

  /// Penanda apakah data berubah (edit/hapus) selama layar ini terbuka.
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();
    _attendance = widget.attendance;
  }

  // =========================================================================
  // AKSI: EDIT
  // =========================================================================
  Future<void> _handleEdit() async {
    final updated = await Navigator.of(context)
        .pushNamed<AttendanceModel>('/form', arguments: _attendance);

    if (updated == null || !mounted) return;

    // Tampilkan data terbaru tanpa harus kembali ke Home.
    setState(() {
      _attendance = updated;
      _hasChanged = true;
    });
  }

  // =========================================================================
  // AKSI: HAPUS (dengan AlertDialog konfirmasi)
  // =========================================================================
  Future<bool> _confirmDelete() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: kCardRadius,
          side: kTegasBorder,
        ),
        title: const Text(
          'Hapus Data Kehadiran?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        content: Text(
          'Data "${_attendance.participantName}" akan dihapus permanen '
          'dari server. Tindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(height: 1.45),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Hapus'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _handleDelete() async {
    final confirmed = await _confirmDelete();
    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);

    try {
      await _apiService.deleteAttendance(_attendance.id!);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Data ${_attendance.participantName} berhasil dihapus.',
          ),
          backgroundColor: AppColors.hadir,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus data: $error'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // =========================================================================
  // BUILD
  // =========================================================================
  @override
  Widget build(BuildContext context) {
    final data = _attendance;

    return PopScope(
      // Selalu tangkap back button agar Home tahu apakah data berubah.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(_hasChanged);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Detail Kehadiran',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          actions: <Widget>[
            IconButton(
              tooltip: 'Edit data',
              onPressed: _isDeleting ? null : _handleEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Hapus data',
              onPressed: _isDeleting ? null : _handleDelete,
              icon: _isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildHeaderCard(data),
                const SizedBox(height: 16),
                _buildDetailCard(data),
                const SizedBox(height: 16),
                _buildNotesCard(data),
                const SizedBox(height: 16),
                _buildPhotoCard(data),
                const SizedBox(height: 24),
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Kartu identitas utama (avatar, nama, kampus, badge status).
  Widget _buildHeaderCard(AttendanceModel data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[AppColors.pcmNavy, AppColors.pcmBlueDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: kCardRadius,
        border: Border.all(color: AppColors.pcmNavyDark, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.4),
                    width: 1.2,
                  ),
                ),
                child: Text(
                  data.initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      data.participantName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.school_outlined,
                          size: 14,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            data.university,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              StatusBadge(status: data.attendanceStatus),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Text(
                  'ID #${data.id ?? '-'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Kartu berisi seluruh field data kehadiran.
  Widget _buildDetailCard(AttendanceModel data) {
    return _SectionCard(
      title: 'Informasi Kehadiran',
      icon: Icons.badge_outlined,
      child: Column(
        children: <Widget>[
          _DetailRow(
            icon: Icons.event_outlined,
            label: 'Nama Event',
            value: data.eventName,
            isLast: false,
          ),
          _DetailRow(
            icon: Icons.fact_check_outlined,
            label: 'Status',
            value: data.attendanceStatus,
            isLast: false,
            valueColor: StatusStyle.foreground(data.attendanceStatus),
          ),
          _DetailRow(
            icon: Icons.chat_outlined,
            label: 'Nomor WhatsApp',
            value: data.whatsappNumber,
            isLast: false,
          ),
          _DetailRow(
            icon: Icons.school_outlined,
            label: 'Asal Kampus',
            value: data.university,
            isLast: false,
          ),
          _DetailRow(
            icon: Icons.schedule,
            label: 'Waktu Input',
            value: data.formattedCreatedAt,
            isLast: true,
          ),
        ],
      ),
    );
  }

  /// Kartu catatan tambahan (opsional).
  Widget _buildNotesCard(AttendanceModel data) {
    final notes = data.notes?.trim() ?? '';

    return _SectionCard(
      title: 'Catatan Peserta',
      icon: Icons.sticky_note_2_outlined,
      child: notes.isEmpty
          ? const Text(
              'Tidak ada catatan untuk peserta ini.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.muted,
                fontStyle: FontStyle.italic,
              ),
            )
          : Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
              ),
              child: Text(
                notes,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.ink,
                  height: 1.55,
                ),
              ),
            ),
    );
  }

  /// Kartu foto bukti kehadiran.
  Widget _buildPhotoCard(AttendanceModel data) {
    final photoPath = data.photoPath?.trim() ?? '';

    return _SectionCard(
      title: 'Foto Bukti Kehadiran',
      icon: Icons.photo_camera_outlined,
      child: photoPath.isEmpty
          ? const Text(
              'Peserta ini tidak melampirkan foto dokumentasi.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.muted,
                fontStyle: FontStyle.italic,
              ),
            )
          : Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Row(
                    children: <Widget>[
                      Icon(
                        Icons.image_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Foto tersimpan di perangkat pengunggah',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    photoPath,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isDeleting ? null : _handleDelete,
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Hapus Data'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger, width: 1.2),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: _isDeleting ? null : _handleEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit Data'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(
                  color: AppColors.primaryDark,
                  width: 1.2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu seksi dengan judul dan ikon.
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: kCardRadius,
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 17, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 18, thickness: 1),
          child,
        ],
      ),
    );
  }
}

/// Satu baris detail label + nilai.
class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;
  final Color? valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isLast,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 15, color: AppColors.muted),
            const SizedBox(width: 8),
            SizedBox(
              width: 104,
              child: Text(
                label,
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? AppColors.ink,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
        if (!isLast)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, thickness: 0.8),
          ),
      ],
    );
  }
}
