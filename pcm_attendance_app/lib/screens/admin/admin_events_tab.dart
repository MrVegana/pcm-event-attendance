import 'package:flutter/material.dart';

import '../../models/attendance_model.dart';
import '../../models/event_model.dart';
import '../../models/officer_model.dart';
import '../../services/api_service.dart';
import '../../widgets/pill_badge.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import '../event_detail_screen.dart';
import '../event_form_screen.dart';

/// Tab Kelola Event untuk Admin BPH.
class AdminEventsTab extends StatefulWidget {
  final ApiService apiService;

  const AdminEventsTab({super.key, required this.apiService});

  @override
  State<AdminEventsTab> createState() => _AdminEventsTabState();
}

class _AdminEventsTabState extends State<AdminEventsTab> {
  List<EventModel> _events = <EventModel>[];
  List<OfficerModel> _officers = <OfficerModel>[];
  List<AttendanceModel> _attendances = <AttendanceModel>[];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        widget.apiService.fetchEvents(),
        widget.apiService.fetchOfficers(),
        widget.apiService.fetchAttendances(),
      ]);
      if (!mounted) return;
      setState(() {
        _events = results[0] as List<EventModel>;
        _officers = results[1] as List<OfficerModel>;
        _attendances = results[2] as List<AttendanceModel>;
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

  Future<void> _openEventDetail(EventModel event) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EventDetailScreen(
          event: event,
          officers: _officers,
          attendances: _attendances,
          apiService: widget.apiService,
        ),
      ),
    );
    if (mounted) await _loadEvents(showSpinner: false);
  }

  Future<void> _openForm({EventModel? event}) async {
    final saved = await Navigator.of(context).push<EventModel>(
      MaterialPageRoute<EventModel>(
        builder: (_) =>
            EventFormScreen(event: event, apiService: widget.apiService),
      ),
    );
    if (saved == null || !mounted) return;
    await _loadEvents(showSpinner: false);
  }

  Future<void> _deleteEvent(EventModel event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: kCardRadius,
          side: kTegasBorder,
        ),
        title: const Text(
          'Hapus Kegiatan?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Text(
          'Kegiatan "${event.title}" akan dihapus. Catatan kehadiran yang '
          'sudah ada tetap tersimpan.',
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
      await widget.apiService.deleteEvent(event.id!);
      if (!mounted) return;
      setState(() {
        _events = _events.where((item) => item.id != event.id).toList();
      });
      _showSnackBar('Kegiatan ${event.title} berhasil dihapus.');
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
      return const LoadingState(message: 'Memuat daftar kegiatan...');
    }
    if (_errorMessage != null) {
      return ErrorState(message: _errorMessage!, onRetry: _loadEvents);
    }
    if (_events.isEmpty) {
      return EmptyState(
        icon: Icons.event_busy_outlined,
        title: 'Belum Ada Kegiatan',
        message:
            'Tambahkan kegiatan PCM agar pelayan dapat mengisi absensinya.',
        action: FilledButton.icon(
          onPressed: () => _openForm(),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Tambah Event'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadEvents(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 14),
          ..._events.map(_buildEventCard),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Kelola Event',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                '${_events.length} kegiatan terjadwal',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: () => _openForm(),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Tambah Event'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }

  int _filledOfficerCount(EventModel event) {
    final submitted = _attendances
        .where((attendance) => attendance.eventName == event.title)
        .map(
          (attendance) =>
              attendance.officerId?.toString() ?? attendance.name.trim(),
        )
        .toSet()
        .length;
    final total = _officers.length;
    return submitted > total ? total : submitted;
  }

  Widget _buildEventCard(EventModel event) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: kTegasBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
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
                          fontSize: 15,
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
            const SizedBox(height: 10),
            _metaRow(Icons.calendar_month_outlined, event.formattedDate),
            const SizedBox(height: 5),
            _metaRow(Icons.place_outlined, event.location),
            if ((event.description ?? '').trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                event.description!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 9),
            Align(
              alignment: Alignment.centerLeft,
              child: Tooltip(
                message: 'Lihat rincian pelayan event ini',
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => _openEventDetail(event),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: PillBadge(
                      label:
                          '${_filledOfficerCount(event)}/${_officers.length} pelayan mengisi',
                      icon: Icons.how_to_reg_outlined,
                      background: AppColors.pcmIce,
                      foreground: AppColors.pcmNavy,
                    ),
                  ),
                ),
              ),
            ),
            const Divider(height: 18, thickness: 1),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _openEventDetail(event),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text('Detail'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _openForm(event: event),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _deleteEvent(event),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 17,
                      color: AppColors.danger,
                    ),
                    label: const Text(
                      'Hapus',
                      style: TextStyle(color: AppColors.danger),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaRow(IconData icon, String value) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
