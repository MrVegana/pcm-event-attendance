import 'package:flutter/material.dart';

import '../../models/attendance_model.dart';
import '../../models/event_model.dart';
import '../../models/officer_model.dart';
import '../../services/api_service.dart';
import '../../widgets/attendance_card.dart';
import '../../widgets/photo_evidence.dart';
import '../../widgets/pill_badge.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import '../attendance_detail_screen.dart';
import '../officer_attendance_screen.dart';

/// Tab Event & Absensi untuk Portal Officer.
class OfficerEventsTab extends StatefulWidget {
  final OfficerModel officer;
  final ApiService apiService;

  const OfficerEventsTab({
    super.key,
    required this.officer,
    required this.apiService,
  });

  @override
  State<OfficerEventsTab> createState() => _OfficerEventsTabState();
}

class _OfficerEventsTabState extends State<OfficerEventsTab> {
  List<EventModel> _events = <EventModel>[];
  List<AttendanceModel> _myAttendances = <AttendanceModel>[];
  bool _isLoading = true;
  String? _errorMessage;
  String _eventFilter = 'Semua';

  static const List<String> _eventFilters = <String>[
    'Semua',
    'Belum Diisi',
    'Sudah Diisi',
  ];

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
        widget.apiService.fetchEvents(),
        widget.apiService.fetchAttendances(officerName: widget.officer.name),
      ]);
      if (!mounted) return;
      final attendances = results[1] as List<AttendanceModel>;
      setState(() {
        _events = results[0] as List<EventModel>;
        _myAttendances = attendances.where(_belongsToMe).toList();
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

  AttendanceModel? _attendanceFor(EventModel event) {
    for (final attendance in _myAttendances) {
      if (attendance.eventName == event.title) return attendance;
    }
    return null;
  }

  List<AttendanceModel> get _additionalActivities {
    final eventTitles = _events.map((event) => event.title).toSet();
    return _myAttendances
        .where((item) => !eventTitles.contains(item.eventName))
        .toList();
  }

  int get _filledEventCount {
    return _events.where((event) => _attendanceFor(event) != null).length;
  }

  List<EventModel> get _filteredEvents {
    return switch (_eventFilter) {
      'Belum Diisi' =>
        _events.where((event) => _attendanceFor(event) == null).toList(),
      'Sudah Diisi' =>
        _events.where((event) => _attendanceFor(event) != null).toList(),
      _ => _events,
    };
  }

  Future<void> _openAttendance({
    EventModel? event,
    AttendanceModel? attendance,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => OfficerAttendanceScreen(
          officer: widget.officer,
          event: event,
          attendance: attendance,
          apiService: widget.apiService,
        ),
      ),
    );
    if (saved == true) {
      await _loadData(showSpinner: false);
    }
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
      return const LoadingState(message: 'Memuat event & absensi...');
    }
    if (_errorMessage != null) {
      return ErrorState(message: _errorMessage!, onRetry: _loadData);
    }

    final additional = _additionalActivities;
    final filteredEvents = _filteredEvents;

    return RefreshIndicator(
      onRefresh: () => _loadData(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 12),
          _buildEventFilters(),
          const SizedBox(height: 10),
          const Text(
            'Event dari Admin',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (_events.isEmpty)
            const _InfoBox(
              icon: Icons.event_busy_outlined,
              message:
                  'Belum ada event dari Admin BPH. Anda tetap bisa mencatat '
                  'kegiatan PCM tambahan melalui tombol di atas.',
            )
          else if (filteredEvents.isEmpty)
            _InfoBox(
              icon: Icons.filter_alt_off_outlined,
              message: _eventFilter == 'Belum Diisi'
                  ? 'Semua event dari Admin sudah Anda isi.'
                  : 'Belum ada event yang sudah Anda isi.',
            )
          else
            ...filteredEvents.map(_buildEventCard),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Kegiatan Lain Saya',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              PillBadge(
                label: '${additional.length} catatan',
                icon: Icons.notes_outlined,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (additional.isEmpty)
            const _InfoBox(
              icon: Icons.add_circle_outline,
              message:
                  'Belum ada kegiatan tambahan. Gunakan tombol '
                  '"Tambah Kegiatan Lain" untuk mencatat kegiatan PCM lain.',
            )
          else
            ...additional.map(
              (attendance) => AttendanceCard(
                key: ValueKey<int?>(attendance.id),
                attendance: attendance,
                onDetail: () => _openDetail(attendance),
                onEdit: () => _openAttendance(attendance: attendance),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEventFilters() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _eventFilters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _eventFilters[index];
          final isSelected = _eventFilter == filter;
          return ChoiceChip(
            label: Text(filter),
            selected: isSelected,
            showCheckmark: false,
            onSelected: (_) => setState(() => _eventFilter = filter),
            labelStyle: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : AppColors.ink,
            ),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.cardSurface,
            side: BorderSide(
              color: isSelected ? AppColors.primary : AppColors.border,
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

  Widget _buildHeader() {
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
                Icons.event_available_outlined,
                color: Colors.white,
                size: 19,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Event & Absensi',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.95),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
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
                  '$_filledEventCount/${_events.length} terisi',
                  style: const TextStyle(
                    color: AppColors.pcmNavyDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.officer.name} • ${widget.officer.division}',
            style: const TextStyle(
              color: Color(0xFFBBD6F5),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _openAttendance(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Kegiatan Lain'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.pcmNavy,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventCard(EventModel event) {
    final attendance = _attendanceFor(event);
    final hasPhoto = (attendance?.photoPath ?? '').trim().isNotEmpty;
    final isFilled = attendance != null;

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        event.title,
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
                      PillBadge(
                        label: event.category,
                        icon: Icons.category_outlined,
                        background: AppColors.izinBg,
                        foreground: AppColors.izin,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.calendar_month_outlined,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${event.formattedDate} • ${event.location}',
                    maxLines: 2,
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
            if ((event.description ?? '').trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                event.description!,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.muted,
                  height: 1.4,
                ),
              ),
            ],
            const Divider(height: 18, thickness: 1),
            if (!isFilled)
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Belum diisi',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openAttendance(event: event),
                    icon: const Icon(Icons.edit_note, size: 18),
                    label: const Text('Isi Absensi'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              )
            else ...<Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  StatusBadge(status: attendance.status),
                  Text(
                    attendance.formattedCreatedAt,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                  if (hasPhoto)
                    const PillBadge(
                      label: 'Bukti foto',
                      icon: Icons.photo_camera_outlined,
                      background: AppColors.hadirBg,
                      foreground: AppColors.hadir,
                    ),
                ],
              ),
              if (attendance.notes.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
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
                const SizedBox(height: 8),
                PhotoEvidence(photoPath: attendance.photoPath, height: 110),
              ],
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 4,
                runSpacing: 2,
                children: <Widget>[
                  TextButton.icon(
                    onPressed: () => _openDetail(attendance),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text('Detail'),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        _openAttendance(event: event, attendance: attendance),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Ubah Absensi'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String message;

  const _InfoBox({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: kCardRadius,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
