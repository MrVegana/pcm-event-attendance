import 'package:flutter/material.dart';

import '../../models/attendance_model.dart';
import '../../models/attendance_stats.dart';
import '../../models/officer_model.dart';
import '../../services/api_service.dart';
import '../../widgets/certificate_badge.dart';
import '../../widgets/photo_evidence.dart';
import '../../widgets/pill_badge.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import '../attendance_detail_screen.dart';

/// Tab Rekap Saya untuk Portal Officer.
class OfficerRecapTab extends StatefulWidget {
  final OfficerModel officer;
  final ApiService apiService;

  const OfficerRecapTab({
    super.key,
    required this.officer,
    required this.apiService,
  });

  @override
  State<OfficerRecapTab> createState() => _OfficerRecapTabState();
}

class _OfficerRecapTabState extends State<OfficerRecapTab> {
  List<AttendanceModel> _attendances = <AttendanceModel>[];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadAttendances();
  }

  Future<void> _loadAttendances({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final data = await widget.apiService.fetchAttendances(
        officerName: widget.officer.name,
      );
      if (!mounted) return;
      setState(() {
        _attendances = data.where(_belongsToMe).toList();
        _isLoading = false;
        _errorMessage = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan tak terduga: $error';
      });
    }
  }

  bool _belongsToMe(AttendanceModel item) {
    if (item.officerId != null) return item.officerId == widget.officer.id;
    return item.name == widget.officer.name;
  }

  Future<void> _openDetail(AttendanceModel attendance) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AttendanceDetailScreen(
          attendance: attendance,
          apiService: widget.apiService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingState(message: 'Memuat rekap kehadiran...');
    }
    if (_errorMessage != null) {
      return ErrorState(message: _errorMessage!, onRetry: _loadAttendances);
    }

    final stats = AttendanceStats.fromList(_attendances);

    return RefreshIndicator(
      onRefresh: () => _loadAttendances(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          _buildSummaryCard(stats),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Riwayat Kehadiran',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                '${_attendances.length} catatan',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_attendances.isEmpty)
            const EmptyState(
              icon: Icons.bar_chart_outlined,
              title: 'Belum Ada Riwayat',
              message:
                  'Isi absensi pada tab Event & Absensi untuk melihat '
                  'rekap kehadiran pribadi di sini.',
            )
          else
            ..._attendances.map(_buildHistoryCard),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(AttendanceModel attendance) {
    final hasPhoto = (attendance.photoPath ?? '').trim().isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: kTegasBorder,
      ),
      child: InkWell(
        onTap: () => _openDetail(attendance),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.izinBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.pcmBlue),
                    ),
                    child: const Icon(
                      Icons.event_outlined,
                      size: 20,
                      color: AppColors.izin,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      attendance.eventName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: attendance.status),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: <Widget>[
                  const Icon(Icons.schedule, size: 13, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      attendance.formattedCreatedAt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  PillBadge(
                    label: hasPhoto ? 'Ada Bukti Foto' : 'Tanpa Foto',
                    icon: hasPhoto
                        ? Icons.photo_camera_outlined
                        : Icons.no_photography_outlined,
                    background: hasPhoto
                        ? AppColors.izinBg
                        : AppColors.netralBg,
                    foreground: hasPhoto ? AppColors.izin : AppColors.muted,
                  ),
                ],
              ),
              if (attendance.notes.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  attendance.notes,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
              if (hasPhoto) ...<Widget>[
                const SizedBox(height: 10),
                PhotoEvidence(photoPath: attendance.photoPath, height: 120),
              ],
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _openDetail(attendance),
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: const Text('Detail'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCertificateProgress(AttendanceStats stats) {
    final progress = (stats.percentage / 100).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LayoutBuilder(
          builder: (context, constraints) {
            final marker = (constraints.maxWidth * 0.75 - 1)
                .clamp(0.0, constraints.maxWidth - 2)
                .toDouble();
            return SizedBox(
              height: 8,
              child: Stack(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        stats.eligibleForCertificate
                            ? AppColors.hadir
                            : AppColors.pcmAmber,
                      ),
                    ),
                  ),
                  Positioned(
                    left: marker,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 2,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        const Row(
          children: <Widget>[
            Expanded(
              child: Text(
                '0%',
                style: TextStyle(fontSize: 9.5, color: Color(0xFFBBD6F5)),
              ),
            ),
            Expanded(
              child: Text(
                'Target 75%',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 9.5, color: Color(0xFFBBD6F5)),
              ),
            ),
            Expanded(
              child: Text(
                '100%',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 9.5, color: Color(0xFFBBD6F5)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(AttendanceStats stats) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[AppColors.pcmNavy, AppColors.pcmBlueDeep],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: kCardRadius,
        border: Border.all(color: AppColors.pcmNavyDark, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.insights_outlined,
                color: Colors.white,
                size: 19,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Rekap Saya',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.95),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      widget.officer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFBBD6F5),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.pcmAmber,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${stats.percentageRounded}% Hadir',
                  style: const TextStyle(
                    color: AppColors.pcmNavyDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _SummaryStat(
                  label: 'Hadir',
                  value: '${stats.hadir}',
                  color: const Color(0xFF7CE8A4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryStat(
                  label: 'Menyusul',
                  value: '${stats.menyusul}',
                  color: const Color(0xFFFFC46B),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryStat(
                  label: 'Izin',
                  value: '${stats.izin}',
                  color: const Color(0xFF9BC8FF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildCertificateProgress(stats),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Total ${stats.total} kegiatan tercatat',
                  style: const TextStyle(
                    color: Color(0xFFBBD6F5),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              CertificateBadge(
                eligible: stats.eligibleForCertificate,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            stats.eligibleForCertificate
                ? 'Kehadiran Anda sudah memenuhi ambang 75% untuk sertifikat.'
                : 'Kehadiran minimal 75% diperlukan untuk layak sertifikat.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 10.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
