import 'package:flutter/material.dart';

import '../models/attendance_model.dart';
import '../models/event_model.dart';
import '../models/officer_model.dart';
import '../services/api_service.dart';
import '../widgets/attendance_photo_field.dart';
import '../widgets/pill_badge.dart';
import '../widgets/status_badge.dart';

/// Form pengisian absensi untuk Portal Officer.
///
/// Dapat dipakai untuk event dari Admin BPH maupun kegiatan tambahan
/// yang dicatat sendiri oleh pelayan.
class OfficerAttendanceScreen extends StatefulWidget {
  final OfficerModel officer;
  final EventModel? event;
  final AttendanceModel? attendance;
  final ApiService? apiService;

  const OfficerAttendanceScreen({
    super.key,
    required this.officer,
    this.event,
    this.attendance,
    this.apiService,
  });

  @override
  State<OfficerAttendanceScreen> createState() =>
      _OfficerAttendanceScreenState();
}

class _OfficerAttendanceScreenState extends State<OfficerAttendanceScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ApiService _apiService = widget.apiService ?? ApiService();

  late final TextEditingController _eventNameController;
  late final TextEditingController _notesController;

  String? _selectedStatus;
  String? _photoPath;
  bool _isSaving = false;

  bool get _isEditMode => widget.attendance?.id != null;
  bool get _isCustomEvent => widget.event == null;

  @override
  void initState() {
    super.initState();
    final existing = widget.attendance;
    _eventNameController = TextEditingController(
      text: existing?.eventName ?? widget.event?.title ?? '',
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _selectedStatus = existing == null
        ? null
        : normalizeAttendanceStatus(existing.status);
    if (_selectedStatus != null && !kStatusOptions.contains(_selectedStatus)) {
      _selectedStatus = kStatusOptions.first;
    }
    _photoPath = existing?.photoPath;
  }

  @override
  void dispose() {
    _eventNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showSnackBar('Periksa kembali isian absensi Anda.', isError: true);
      return;
    }
    if (_selectedStatus == null) {
      _showSnackBar('Pilih status kehadiran terlebih dahulu.', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    final payload = AttendanceModel(
      id: widget.attendance?.id,
      officerId: widget.officer.id,
      name: widget.officer.name,
      division: widget.officer.division,
      campus: widget.officer.campus,
      whatsapp: widget.officer.whatsapp,
      eventName: _eventNameController.text.trim(),
      status: _selectedStatus!,
      notes: _notesController.text.trim(),
      photoPath: _photoPath,
      createdAt: widget.attendance?.createdAt,
    );

    try {
      final saved = _isEditMode
          ? await _apiService.updateAttendance(widget.attendance!.id!, payload)
          : await _apiService.createAttendance(payload);

      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar(
        'Absensi ${saved.eventName} berhasil disimpan sebagai ${saved.status}.',
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar(error.message, isError: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar('Gagal menyimpan absensi: $error', isError: true);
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Ubah Absensi' : 'Isi Absensi',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildOfficerBanner(),
                const SizedBox(height: 14),
                if (_isCustomEvent) ...<Widget>[
                  TextFormField(
                    controller: _eventNameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Nama kegiatan wajib diisi.'
                        : null,
                    decoration: _inputDecoration(
                      label: 'Nama Kegiatan *',
                      hint: 'Contoh: Latihan Musik Pelayanan',
                      icon: Icons.event_outlined,
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else
                  _buildEventHeader(widget.event!),
                const SizedBox(height: 14),
                const Text(
                  'Status Kehadiran *',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                _buildStatusSelector(),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _inputDecoration(
                    label: 'Catatan (Opsional)',
                    hint: 'Contoh: menyusul setelah sesi pertama...',
                    icon: Icons.sticky_note_2_outlined,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Bukti Foto Kehadiran (Opsional)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                AttendancePhotoField(
                  initialValue: _photoPath,
                  onChanged: (value) => setState(() => _photoPath = value),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _submit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _isEditMode ? Icons.save_outlined : Icons.add_task,
                        ),
                  label: Text(
                    _isSaving
                        ? 'Menyimpan...'
                        : (_isEditMode ? 'Simpan Perubahan' : 'Simpan Absensi'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOfficerBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.izinBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.izin, width: 1.2),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.badge_outlined, size: 18, color: AppColors.izin),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${widget.officer.name} • ${widget.officer.division}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.izin,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventHeader(EventModel event) {
    return Container(
      padding: const EdgeInsets.all(14),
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
              fontSize: 16,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              const Icon(
                Icons.calendar_month_outlined,
                size: 14,
                color: Color(0xFFBBD6F5),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${event.formattedDate} • ${event.location}',
                  style: const TextStyle(
                    color: Color(0xFFBBD6F5),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if ((event.description ?? '').trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 7),
            Text(
              event.description!,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: kStatusOptions.map((status) {
        final isSelected = _selectedStatus == status;
        final accent = StatusStyle.foreground(status);
        return ChoiceChip(
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(status),
            ],
          ),
          selected: isSelected,
          showCheckmark: false,
          onSelected: (_) => setState(() => _selectedStatus = status),
          selectedColor: accent,
          backgroundColor: AppColors.cardSurface,
          labelStyle: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : AppColors.ink,
          ),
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

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );

    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.muted),
      labelStyle: const TextStyle(fontSize: 13, color: AppColors.ink),
      prefixIcon: Icon(icon, size: 19),
      filled: true,
      fillColor: AppColors.cardSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
      border: border(AppColors.border, 1.2),
      enabledBorder: border(AppColors.border, 1.2),
      focusedBorder: border(AppColors.primary, 1.6),
      errorBorder: border(AppColors.danger, 1.2),
      focusedErrorBorder: border(AppColors.danger, 1.6),
      errorStyle: const TextStyle(fontSize: 11.5),
    );
  }
}
