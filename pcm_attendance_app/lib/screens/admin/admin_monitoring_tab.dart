import 'package:flutter/material.dart';

import '../../models/attendance_model.dart';
import '../../models/attendance_stats.dart';
import '../../services/api_service.dart';
import '../../widgets/attendance_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import '../attendance_detail_screen.dart';
import '../attendance_form_screen.dart';

/// Tab Monitoring Kehadiran untuk Admin BPH.
class AdminMonitoringTab extends StatefulWidget {
  final ApiService apiService;

  const AdminMonitoringTab({super.key, required this.apiService});

  @override
  State<AdminMonitoringTab> createState() => _AdminMonitoringTabState();
}

class _AdminMonitoringTabState extends State<AdminMonitoringTab> {
  final TextEditingController _searchController = TextEditingController();

  List<AttendanceModel> _attendances = <AttendanceModel>[];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedStatus = 'Semua';
  String _selectedDivision = 'Semua';
  String _selectedEvent = 'Semua';
  String _searchQuery = '';

  static const List<String> _statusFilters = <String>[
    'Semua',
    'Hadir',
    'Menyusul',
    'Izin',
  ];

  @override
  void initState() {
    super.initState();
    _loadAttendances();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAttendances({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final data = await widget.apiService.fetchAttendances();
      if (!mounted) return;
      setState(() {
        _attendances = data;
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

  List<String> get _eventOptions {
    final names =
        _attendances
            .map((item) => item.eventName)
            .where((name) => name.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return names;
  }

  List<AttendanceModel> get _filteredAttendances {
    final query = _searchQuery.trim().toLowerCase();
    return _attendances
        .where(
          (item) =>
              _selectedStatus == 'Semua' || item.status == _selectedStatus,
        )
        .where(
          (item) =>
              _selectedDivision == 'Semua' ||
              item.division == _selectedDivision,
        )
        .where(
          (item) =>
              _selectedEvent == 'Semua' || item.eventName == _selectedEvent,
        )
        .where(
          (item) =>
              query.isEmpty ||
              item.name.toLowerCase().contains(query) ||
              item.eventName.toLowerCase().contains(query) ||
              item.campus.toLowerCase().contains(query),
        )
        .toList();
  }

  void _resetFilters() {
    setState(() {
      _selectedStatus = 'Semua';
      _selectedDivision = 'Semua';
      _selectedEvent = 'Semua';
      _searchQuery = '';
      _searchController.clear();
    });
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

  Future<void> _openEdit(AttendanceModel attendance) async {
    final saved = await Navigator.of(context).push<AttendanceModel>(
      MaterialPageRoute<AttendanceModel>(
        builder: (_) => AttendanceFormScreen(
          attendance: attendance,
          apiService: widget.apiService,
        ),
      ),
    );
    if (saved == null || !mounted) return;
    await _loadAttendances(showSpinner: false);
  }

  Future<void> _deleteAttendance(AttendanceModel attendance) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: kCardRadius,
          side: kTegasBorder,
        ),
        title: const Text(
          'Hapus Catatan Kehadiran?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Text(
          'Catatan kehadiran "${attendance.name}" pada ${attendance.eventName} '
          'akan dihapus permanen.',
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
      await widget.apiService.deleteAttendance(attendance.id!);
      if (!mounted) return;
      setState(() {
        _attendances = _attendances
            .where((item) => item.id != attendance.id)
            .toList();
      });
      _showSnackBar('Catatan ${attendance.name} berhasil dihapus.');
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
      return const LoadingState(message: 'Memuat monitoring kehadiran...');
    }
    if (_errorMessage != null) {
      return ErrorState(message: _errorMessage!, onRetry: _loadAttendances);
    }
    if (_attendances.isEmpty) {
      return EmptyState(
        icon: Icons.fact_check_outlined,
        title: 'Belum Ada Catatan Kehadiran',
        message:
            'Catatan kehadiran pelayan akan muncul di sini setelah '
            'Portal Officer digunakan.',
        action: OutlinedButton.icon(
          onPressed: _loadAttendances,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Muat Ulang'),
        ),
      );
    }

    final filtered = _filteredAttendances;
    final stats = AttendanceStats.fromList(_attendances);

    return RefreshIndicator(
      onRefresh: () => _loadAttendances(showSpinner: false),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: 1 + (filtered.isEmpty ? 1 : filtered.length),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildSummaryCard(stats),
                const SizedBox(height: 16),
                _buildSearchField(),
                const SizedBox(height: 10),
                _buildStatusFilters(),
                const SizedBox(height: 8),
                _buildDivisionFilters(),
                const SizedBox(height: 8),
                _buildEventFilters(),
                const SizedBox(height: 12),
                _buildResultBar(filtered.length),
                const SizedBox(height: 6),
              ],
            );
          }

          if (filtered.isEmpty) {
            return _buildFilterEmpty();
          }

          final attendance = filtered[index - 1];
          return AttendanceCard(
            key: ValueKey<int?>(attendance.id),
            attendance: attendance,
            showPhotoStatus: true,
            onDetail: () => _openDetail(attendance),
            onEdit: () => _openEdit(attendance),
            onDelete: () => _deleteAttendance(attendance),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(AttendanceStats stats) {
    return Container(
      padding: const EdgeInsets.all(14),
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
                Icons.monitor_heart_outlined,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Monitoring Kehadiran',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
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
                child: _StatTile(
                  label: 'Total',
                  value: '${stats.total}',
                  icon: Icons.list_alt_outlined,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  label: 'Hadir',
                  value: '${stats.hadir}',
                  icon: Icons.check_circle_outline,
                  color: const Color(0xFF7CE8A4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  label: 'Menyusul',
                  value: '${stats.menyusul}',
                  icon: Icons.schedule,
                  color: const Color(0xFFFFC46B),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  label: 'Izin',
                  value: '${stats.izin}',
                  icon: Icons.info_outline,
                  color: const Color(0xFF9BC8FF),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari nama pelayan, kampus, atau kegiatan...',
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.muted),
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Bersihkan pencarian',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
        filled: true,
        fillColor: AppColors.cardSurface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: kTegasBorder,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: kTegasBorder,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
    );
  }

  Widget _buildStatusFilters() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _statusFilters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final status = _statusFilters[index];
          final isSelected = _selectedStatus == status;
          final accent = status == 'Semua'
              ? AppColors.primary
              : StatusStyle.foreground(status);

          return ChoiceChip(
            label: Text(status),
            selected: isSelected,
            onSelected: (_) => setState(() => _selectedStatus = status),
            showCheckmark: false,
            labelStyle: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : AppColors.ink,
            ),
            selectedColor: accent,
            backgroundColor: AppColors.cardSurface,
            side: BorderSide(
              color: isSelected ? accent : AppColors.border,
              width: 1.2,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDivisionFilters() {
    final options = <String>['Semua', ...kDivisions];
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final division = options[index];
          final isSelected = _selectedDivision == division;
          return FilterChip(
            label: Text(division),
            selected: isSelected,
            showCheckmark: true,
            checkmarkColor: Colors.white,
            onSelected: (_) => setState(() => _selectedDivision = division),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.ink,
            ),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.cardSurface,
            side: const BorderSide(color: AppColors.border, width: 1.2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEventFilters() {
    final options = <String>['Semua', ..._eventOptions];
    return SizedBox(
      height: 38,
      child: Row(
        children: <Widget>[
          const Icon(Icons.event_outlined, size: 15, color: AppColors.muted),
          const SizedBox(width: 5),
          const Text(
            'Kegiatan',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: options.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final event = options[index];
                final isSelected = _selectedEvent == event;
                return FilterChip(
                  label: Text(event),
                  selected: isSelected,
                  showCheckmark: true,
                  checkmarkColor: Colors.white,
                  onSelected: (_) => setState(() => _selectedEvent = event),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.ink,
                  ),
                  selectedColor: AppColors.pcmBlueDeep,
                  backgroundColor: AppColors.cardSurface,
                  side: const BorderSide(color: AppColors.border, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultBar(int totalFiltered) {
    final hasActiveFilter =
        _selectedStatus != 'Semua' ||
        _selectedDivision != 'Semua' ||
        _selectedEvent != 'Semua' ||
        _searchQuery.trim().isNotEmpty;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            'Menampilkan $totalFiltered dari ${_attendances.length} catatan',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (hasActiveFilter)
          TextButton(
            onPressed: _resetFilters,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Reset', style: TextStyle(fontSize: 12.5)),
          ),
      ],
    );
  }

  Widget _buildFilterEmpty() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: kCardRadius,
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        children: <Widget>[
          const Icon(Icons.search_off, size: 32, color: AppColors.muted),
          const SizedBox(height: 10),
          const Text(
            'Tidak Ada Catatan yang Cocok',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Coba ubah kata kunci, status, divisi, atau kegiatan.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _resetFilters,
            icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
            label: const Text('Reset Filter'),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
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
          Icon(icon, size: 15, color: color),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
          const SizedBox(height: 2),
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
