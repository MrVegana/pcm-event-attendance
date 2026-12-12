import 'package:flutter/material.dart';

import '../models/attendance_model.dart';
import '../models/event_model.dart';
import '../models/officer_model.dart';
import '../services/api_service.dart';
import '../widgets/pill_badge.dart';
import '../widgets/status_badge.dart';
import 'attendance_detail_screen.dart';

/// Detail partisipasi pelayan pada satu kegiatan PCM.
///
/// Menampilkan pelayan yang sudah mengisi absensi beserta statusnya, dan
/// pelayan yang belum mengisi beserta nomor WhatsApp-nya.
class EventDetailScreen extends StatefulWidget {
  final EventModel event;
  final List<OfficerModel> officers;
  final List<AttendanceModel> attendances;
  final ApiService? apiService;

  const EventDetailScreen({
    super.key,
    required this.event,
    required this.officers,
    required this.attendances,
    this.apiService,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  final TextEditingController _searchController = TextEditingController();

  late List<OfficerModel> _officers;
  late List<AttendanceModel> _attendances;
  String _searchQuery = '';
  String _selectedDivision = 'Semua';
  String _statusFilter = 'Semua';
  bool _isRefreshing = false;

  static const List<String> _statusFilters = <String>[
    'Semua',
    'Sudah Absen',
    'Hadir',
    'Menyusul',
    'Izin',
    'Belum Absen',
  ];

  @override
  void initState() {
    super.initState();
    _officers = List<OfficerModel>.of(widget.officers);
    _attendances = List<AttendanceModel>.of(widget.attendances);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AttendanceModel> get _eventAttendances {
    final title = widget.event.title.trim().toLowerCase();
    return _attendances
        .where(
          (attendance) => attendance.eventName.trim().toLowerCase() == title,
        )
        .toList();
  }

  AttendanceModel? _attendanceFor(OfficerModel officer) {
    final eventAttendances = _eventAttendances;

    if (officer.id != null) {
      for (final attendance in eventAttendances) {
        if (attendance.officerId == officer.id) return attendance;
      }
    }

    final officerName = officer.name.trim().toLowerCase();
    for (final attendance in eventAttendances) {
      if (attendance.name.trim().toLowerCase() == officerName) {
        return attendance;
      }
    }
    return null;
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _apiService.fetchOfficers(),
        _apiService.fetchAttendances(),
      ]);
      if (!mounted) return;
      setState(() {
        _officers = results[0] as List<OfficerModel>;
        _attendances = results[1] as List<AttendanceModel>;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      _showSnackBar(error.message, isError: true);
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('Gagal memuat ulang data: $error', isError: true);
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _openAttendanceDetail(AttendanceModel attendance) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AttendanceDetailScreen(
          attendance: attendance,
          apiService: _apiService,
        ),
      ),
    );
    if (mounted) await _refresh();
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

  bool _matchesSearchAndDivision(OfficerModel officer) {
    final query = _searchQuery.trim().toLowerCase();
    final matchesSearch =
        query.isEmpty || officer.name.toLowerCase().contains(query);
    final matchesDivision =
        _selectedDivision == 'Semua' || officer.division == _selectedDivision;
    return matchesSearch && matchesDivision;
  }

  @override
  Widget build(BuildContext context) {
    final attended = <OfficerModel>[];
    final missing = <OfficerModel>[];
    var hadir = 0;
    var menyusul = 0;
    var izin = 0;

    for (final officer in _officers) {
      final attendance = _attendanceFor(officer);
      if (attendance == null) {
        missing.add(officer);
        continue;
      }
      attended.add(officer);
      switch (attendance.status) {
        case 'Hadir':
          hadir++;
        case 'Menyusul':
          menyusul++;
        case 'Izin':
          izin++;
      }
    }

    final filteredAttended = attended.where((officer) {
      if (!_matchesSearchAndDivision(officer)) return false;
      final status = _attendanceFor(officer)?.status;
      return switch (_statusFilter) {
        'Belum Absen' => false,
        'Sudah Absen' => true,
        'Hadir' => status == 'Hadir',
        'Menyusul' => status == 'Menyusul',
        'Izin' => status == 'Izin',
        _ => true,
      };
    }).toList();

    final filteredMissing = missing.where((officer) {
      if (!_matchesSearchAndDivision(officer)) return false;
      return _statusFilter == 'Semua' || _statusFilter == 'Belum Absen';
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Detail Event',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Muat ulang data',
            onPressed: _isRefreshing ? null : _refresh,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: SizedBox(
              width: double.infinity,
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: <Widget>[
                    _buildEventHeader(
                      attended: attended,
                      missing: missing,
                      hadir: hadir,
                      menyusul: menyusul,
                      izin: izin,
                    ),
                    const SizedBox(height: 14),
                    _buildSearchField(),
                    const SizedBox(height: 8),
                    _buildDivisionFilters(),
                    const SizedBox(height: 8),
                    _buildStatusFilters(),
                    const SizedBox(height: 14),
                    if (filteredAttended.isNotEmpty) ...<Widget>[
                      _buildSectionTitle(
                        title: 'Sudah Absen',
                        count: filteredAttended.length,
                        icon: Icons.how_to_reg_outlined,
                        color: AppColors.hadir,
                      ),
                      const SizedBox(height: 8),
                      ...filteredAttended.map(_buildAttendedCard),
                      const SizedBox(height: 8),
                    ],
                    if (filteredMissing.isNotEmpty) ...<Widget>[
                      _buildSectionTitle(
                        title: 'Belum Absen',
                        count: filteredMissing.length,
                        icon: Icons.person_off_outlined,
                        color: AppColors.danger,
                      ),
                      const SizedBox(height: 8),
                      ...filteredMissing.map(_buildMissingCard),
                    ],
                    if (filteredAttended.isEmpty && filteredMissing.isEmpty)
                      _buildEmptyFilter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEventHeader({
    required List<OfficerModel> attended,
    required List<OfficerModel> missing,
    required int hadir,
    required int menyusul,
    required int izin,
  }) {
    final event = widget.event;

    return Container(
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
          PillBadge(
            label: event.category,
            icon: Icons.category_outlined,
            background: Colors.white.withValues(alpha: 0.16),
            foreground: Colors.white,
          ),
          const SizedBox(height: 8),
          Text(
            event.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          _headerMetaRow(Icons.calendar_month_outlined, event.formattedDate),
          const SizedBox(height: 5),
          _headerMetaRow(Icons.place_outlined, event.location),
          if ((event.description ?? '').trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              event.description!,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, thickness: 1, color: Color(0x33FFFFFF)),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: _MetricBox(
                  key: const Key('metric-total'),
                  label: 'Total Pelayan',
                  value: '${_officers.length}',
                  icon: Icons.groups_outlined,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricBox(
                  key: const Key('metric-attended'),
                  label: 'Sudah Absen',
                  value: '${attended.length}',
                  icon: Icons.fact_check_outlined,
                  color: const Color(0xFF7CE8A4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricBox(
                  key: const Key('metric-missing'),
                  label: 'Belum Absen',
                  value: '${missing.length}',
                  icon: Icons.person_off_outlined,
                  color: const Color(0xFFFFC46B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              PillBadge(
                label: 'Hadir • $hadir',
                icon: Icons.check_circle_outline,
                background: AppColors.hadirBg,
                foreground: AppColors.hadir,
              ),
              PillBadge(
                label: 'Menyusul • $menyusul',
                icon: Icons.schedule,
                background: AppColors.menyusulBg,
                foreground: AppColors.menyusul,
              ),
              PillBadge(
                label: 'Izin • $izin',
                icon: Icons.info_outline,
                background: AppColors.izinBg,
                foreground: AppColors.izin,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerMetaRow(IconData icon, String value) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 14, color: const Color(0xFFBBD6F5)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Color(0xFFBBD6F5),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari nama pelayan...',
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

  Widget _buildStatusFilters() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: _statusFilters.map((filter) {
        final isSelected = _statusFilter == filter;
        final accent = switch (filter) {
          'Hadir' => AppColors.hadir,
          'Menyusul' => AppColors.menyusul,
          'Izin' => AppColors.izin,
          'Belum Absen' => AppColors.danger,
          _ => AppColors.primary,
        };
        return ChoiceChip(
          label: Text(filter),
          selected: isSelected,
          showCheckmark: false,
          onSelected: (_) => setState(() => _statusFilter = filter),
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
      }).toList(),
    );
  }

  Widget _buildSectionTitle({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
        PillBadge(
          label: '$count pelayan',
          background: color.withValues(alpha: 0.1),
          foreground: color,
        ),
      ],
    );
  }

  Widget _buildAttendedCard(OfficerModel officer) {
    final attendance = _attendanceFor(officer)!;
    final hasPhoto = (attendance.photoPath ?? '').trim().isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: kTegasBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 13, 13, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _OfficerAvatar(initials: officer.initials),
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
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${officer.division} • ${officer.campus}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: attendance.status),
              ],
            ),
            const SizedBox(height: 8),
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
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                PillBadge(
                  label: hasPhoto ? 'Ada Bukti' : 'Tanpa Foto',
                  icon: hasPhoto
                      ? Icons.photo_camera_outlined
                      : Icons.no_photography_outlined,
                  background: hasPhoto ? AppColors.izinBg : AppColors.netralBg,
                  foreground: hasPhoto ? AppColors.izin : AppColors.muted,
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _openAttendanceDetail(attendance),
                icon: const Icon(Icons.visibility_outlined, size: 17),
                label: const Text('Lihat Bukti'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMissingCard(OfficerModel officer) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: kTegasBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _OfficerAvatar(initials: officer.initials, muted: true),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          officer.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const StatusBadge(status: 'Belum Absen'),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${officer.division} • ${officer.campus}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.chat_outlined,
                        size: 13,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          officer.whatsapp,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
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
      ),
    );
  }

  Widget _buildEmptyFilter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: kCardRadius,
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        children: <Widget>[
          const Icon(
            Icons.filter_alt_off_outlined,
            size: 32,
            color: AppColors.muted,
          ),
          const SizedBox(height: 10),
          const Text(
            'Tidak Ada Pelayan yang Cocok',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Coba ubah nama, divisi, atau filter status.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              _searchController.clear();
              setState(() {
                _searchQuery = '';
                _selectedDivision = 'Semua';
                _statusFilter = 'Semua';
              });
            },
            icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
            label: const Text('Reset Filter'),
          ),
        ],
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricBox({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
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
                fontSize: 19,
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
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfficerAvatar extends StatelessWidget {
  final String initials;
  final bool muted;

  const _OfficerAvatar({required this.initials, this.muted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: muted
            ? const LinearGradient(
                colors: <Color>[Color(0xFF94A3B8), Color(0xFF64748B)],
              )
            : const LinearGradient(
                colors: <Color>[AppColors.pcmBlue, AppColors.pcmBlueDeep],
              ),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: muted ? const Color(0xFF64748B) : AppColors.pcmBlueDeep,
        ),
      ),
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
