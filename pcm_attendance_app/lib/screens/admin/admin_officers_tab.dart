import 'package:flutter/material.dart';

import '../../models/attendance_model.dart';
import '../../models/attendance_stats.dart';
import '../../models/officer_model.dart';
import '../../services/api_service.dart';
import '../../widgets/certificate_badge.dart';
import '../../widgets/pill_badge.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import '../officer_form_screen.dart';

/// Tab Anggota & Sertifikat untuk Admin BPH.
class AdminOfficersTab extends StatefulWidget {
  final ApiService apiService;

  const AdminOfficersTab({super.key, required this.apiService});

  @override
  State<AdminOfficersTab> createState() => _AdminOfficersTabState();
}

class _AdminOfficersTabState extends State<AdminOfficersTab> {
  List<OfficerModel> _officers = <OfficerModel>[];
  List<AttendanceModel> _attendances = <AttendanceModel>[];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        widget.apiService.fetchOfficers(),
        widget.apiService.fetchAttendances(),
      ]);
      if (!mounted) return;
      setState(() {
        _officers = results[0] as List<OfficerModel>;
        _attendances = results[1] as List<AttendanceModel>;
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

  AttendanceStats _statsFor(OfficerModel officer) {
    final items = _attendances.where(
      (item) =>
          item.officerId == officer.id ||
          (item.officerId == null && item.name == officer.name),
    );
    return AttendanceStats.fromList(items);
  }

  Future<void> _openAddForm() async {
    final saved = await Navigator.of(context).push<OfficerModel>(
      MaterialPageRoute<OfficerModel>(
        builder: (_) => OfficerFormScreen(apiService: widget.apiService),
      ),
    );
    if (saved == null || !mounted) return;
    await _loadData(showSpinner: false);
  }

  Future<void> _resetPin(OfficerModel officer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: kCardRadius,
          side: kTegasBorder,
        ),
        title: const Text(
          'Reset PIN Pelayan?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Text(
          'PIN ${officer.name} akan direset ke 4 digit terakhir nomor '
          'WhatsApp (${officer.whatsapp}).',
          style: const TextStyle(height: 1.45),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.lock_reset, size: 18),
            label: const Text('Reset PIN'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final newPin = await widget.apiService.updateOfficerPin(
        officerId: officer.id!,
        resetByAdmin: true,
      );
      if (!mounted) return;
      _showSnackBar('PIN ${officer.name} direset menjadi $newPin.');
    } on ApiException catch (error) {
      if (!mounted) return;
      _showSnackBar(error.message, isError: true);
    }
  }

  Future<void> _deleteOfficer(OfficerModel officer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: kCardRadius,
          side: kTegasBorder,
        ),
        title: const Text(
          'Hapus Pelayan?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Text(
          '${officer.name} akan dihapus dari direktori. Catatan kehadiran '
          'lama tetap tersimpan tanpa terhubung ke akun pelayan.',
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
    if (confirmed != true || !mounted) return;

    try {
      await widget.apiService.deleteOfficer(officer.id!);
      if (!mounted) return;
      await _loadData(showSpinner: false);
      if (!mounted) return;
      _showSnackBar('Pelayan ${officer.name} berhasil dihapus.');
    } on ApiException catch (error) {
      if (!mounted) return;
      _showSnackBar(error.message, isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.danger : AppColors.hadir,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingState(message: 'Memuat data pelayan...');
    }
    if (_errorMessage != null) {
      return ErrorState(message: _errorMessage!, onRetry: _loadData);
    }
    if (_officers.isEmpty) {
      return EmptyState(
        icon: Icons.group_off_outlined,
        title: 'Belum Ada Pelayan',
        message: 'Tambahkan pelayan PCM untuk mulai mencatat kehadiran.',
        action: FilledButton.icon(
          onPressed: _openAddForm,
          icon: const Icon(Icons.person_add_alt_1, size: 18),
          label: const Text('Tambah Pelayan'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadData(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 12),
          ..._officers.map(_buildOfficerCard),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Anggota & Sertifikat',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            PillBadge(
              label: '${_officers.length} pelayan',
              icon: Icons.groups_outlined,
              background: AppColors.izinBg,
              foreground: AppColors.izin,
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Kelayakan sertifikat dihitung dari kehadiran minimal 75%.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _openAddForm,
          icon: const Icon(Icons.person_add_alt_1, size: 18),
          label: const Text('Tambah Pelayan'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildOfficerCard(OfficerModel officer) {
    final stats = _statsFor(officer);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: kTegasBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[AppColors.pcmBlue, AppColors.pcmBlueDeep],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.pcmBlueDeep),
                  ),
                  child: Text(
                    officer.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        officer.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: <Widget>[
                          PillBadge(
                            label: officer.division,
                            background: AppColors.izinBg,
                            foreground: AppColors.izin,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              officer.campus,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus pelayan',
                  onPressed: () => _deleteOfficer(officer),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Row(
              children: <Widget>[
                Expanded(
                  child: _MiniStat(
                    label: 'Hadir',
                    value: '${stats.hadir}',
                    color: AppColors.hadir,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _MiniStat(
                    label: 'Menyusul',
                    value: '${stats.menyusul}',
                    color: AppColors.menyusul,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _MiniStat(
                    label: 'Izin',
                    value: '${stats.izin}',
                    color: AppColors.izin,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (stats.percentage / 100).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: AppColors.netralBg,
                valueColor: AlwaysStoppedAnimation<Color>(
                  stats.eligibleForCertificate
                      ? AppColors.hadir
                      : AppColors.pcmBlueDeep,
                ),
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${stats.percentageRounded}% kehadiran • ${stats.total} kegiatan',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CertificateBadge(
                  eligible: stats.eligibleForCertificate,
                  compact: true,
                ),
              ],
            ),
            const Divider(height: 18, thickness: 1),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _resetPin(officer),
                icon: const Icon(Icons.lock_reset, size: 17),
                label: const Text('Reset PIN'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: <Widget>[
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
