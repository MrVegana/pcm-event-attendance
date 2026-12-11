import 'package:flutter/material.dart';

import '../models/attendance_model.dart';
import '../services/api_service.dart';
import '../widgets/photo_evidence.dart';
import '../widgets/status_badge.dart';
import 'attendance_form_screen.dart';

/// Layar detail satu catatan kehadiran pelayan.
///
/// Menampilkan seluruh field data, catatan, dan bukti foto kehadiran.
class AttendanceDetailScreen extends StatefulWidget {
  final AttendanceModel attendance;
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
  late AttendanceModel _attendance;

  @override
  void initState() {
    super.initState();
    _attendance = widget.attendance;
  }

  Future<void> _openEditForm() async {
    final updated = await Navigator.of(context).push<AttendanceModel>(
      MaterialPageRoute<AttendanceModel>(
        builder: (_) => AttendanceFormScreen(
          attendance: _attendance,
          apiService: widget.apiService,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() => _attendance = updated);
  }

  @override
  Widget build(BuildContext context) {
    final data = _attendance;
    final hasPhoto = (data.photoPath ?? '').trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Detail Kehadiran',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: SizedBox(
              width: double.infinity,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _buildHeaderCard(data),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'Informasi Kehadiran',
                      icon: Icons.badge_outlined,
                      child: Column(
                        children: <Widget>[
                          _DetailRow(
                            icon: Icons.event_outlined,
                            label: 'Kegiatan',
                            value: data.eventName,
                            isLast: false,
                          ),
                          _DetailRow(
                            icon: Icons.account_tree_outlined,
                            label: 'Divisi',
                            value: data.division,
                            isLast: false,
                          ),
                          _DetailRow(
                            icon: Icons.school_outlined,
                            label: 'Kampus',
                            value: data.campus,
                            isLast: false,
                          ),
                          _DetailRow(
                            icon: Icons.chat_outlined,
                            label: 'WhatsApp',
                            value: data.whatsapp,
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
                    ),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'Catatan Pelayan',
                      icon: Icons.sticky_note_2_outlined,
                      child: data.notes.trim().isEmpty
                          ? const Text(
                              'Tidak ada catatan untuk kegiatan ini.',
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
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                data.notes,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.ink,
                                  height: 1.55,
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'Bukti Foto Kehadiran',
                      icon: Icons.photo_camera_outlined,
                      child: hasPhoto
                          ? PhotoEvidence(
                              photoPath: data.photoPath,
                              height: 220,
                            )
                          : const Text(
                              'Belum ada foto bukti yang dilampirkan.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.muted,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _openEditForm,
                        icon: const Icon(Icons.photo_camera_back_outlined),
                        label: const Text('Ubah Absensi / Lengkapi Bukti'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(
                            color: AppColors.primary,
                            width: 1.2,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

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
                      data.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${data.division} • ${data.campus}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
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
              StatusBadge(status: data.status),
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
}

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

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isLast,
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
              width: 96,
              child: Text(
                label,
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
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
