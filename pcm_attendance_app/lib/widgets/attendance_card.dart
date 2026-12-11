import 'package:flutter/material.dart';

import '../models/attendance_model.dart';
import '../services/api_service.dart';
import 'status_badge.dart';

/// Kartu ringkas satu peserta event PCM.
///
/// Menampilkan identitas peserta, event, status kehadiran, nomor WhatsApp,
/// waktu input, serta tombol aksi Detail / Edit / Hapus.
class AttendanceCard extends StatefulWidget {
  final AttendanceModel attendance;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  /// Dipanggil setelah data berhasil dihapus dari server.
  final ValueChanged<AttendanceModel> onDeleted;

  /// Opsional: dipakai untuk menyuntikkan service tiruan saat pengujian.
  final ApiService? apiService;

  const AttendanceCard({
    super.key,
    required this.attendance,
    required this.onTap,
    required this.onEdit,
    required this.onDeleted,
    this.apiService,
  });

  @override
  State<AttendanceCard> createState() => _AttendanceCardState();
}

class _AttendanceCardState extends State<AttendanceCard> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  bool _isDeleting = false;

  /// Konfirmasi AlertDialog sebelum menghapus data.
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
          'Data "${widget.attendance.participantName}" akan dihapus permanen '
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
              backgroundColor: const Color(0xFFB3261E),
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
      await _apiService.deleteAttendance(widget.attendance.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Data ${widget.attendance.participantName} berhasil dihapus.',
          ),
          backgroundColor: AppColors.hadir,
          behavior: SnackBarBehavior.floating,
        ),
      );
      widget.onDeleted(widget.attendance);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: const Color(0xFFB3261E),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.attendance;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: kTegasBorder,
      ),
      child: InkWell(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // ---------- Baris identitas + badge status ----------
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _InitialAvatar(initials: data.initials),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          data.participantName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.school_outlined,
                              size: 14,
                              color: AppColors.muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                data.university,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: data.attendanceStatus),
                ],
              ),

              const SizedBox(height: 12),

              // ---------- Info event & WhatsApp ----------
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.08),
                  ),
                ),
                child: Column(
                  children: <Widget>[
                    _InfoRow(
                      icon: Icons.event_outlined,
                      label: 'Event',
                      value: data.eventName,
                    ),
                    const SizedBox(height: 6),
                    _InfoRow(
                      icon: Icons.chat_outlined,
                      label: 'WhatsApp',
                      value: data.whatsappNumber,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // ---------- Timestamp ----------
              Row(
                children: <Widget>[
                  const Icon(Icons.schedule, size: 13, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Input: ${data.formattedCreatedAt}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),

              const Divider(height: 18, thickness: 1),

              // ---------- Tombol aksi ----------
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextButton.icon(
                      onPressed: widget.onTap,
                      icon: const Icon(Icons.visibility_outlined, size: 17),
                      label: const Text('Detail'),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _isDeleting ? null : widget.onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Edit'),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _isDeleting ? null : _handleDelete,
                      icon: _isDeleting
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.delete_outline,
                              size: 17,
                              color: Color(0xFFB3261E),
                            ),
                      label: const Text(
                        'Hapus',
                        style: TextStyle(color: Color(0xFFB3261E)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Avatar bulat berisi inisial nama peserta.
class _InitialAvatar extends StatelessWidget {
  final String initials;

  const _InitialAvatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[AppColors.pcmBlue, AppColors.pcmBlueDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.pcmBlueDeep, width: 1.2),
      ),
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 15,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Satu baris label + nilai dengan ikon di kiri.
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 6),
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
