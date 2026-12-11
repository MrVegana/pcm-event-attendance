import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/attendance_model.dart';
import '../services/api_service.dart';
import '../widgets/attendance_photo_field.dart';
import '../widgets/status_badge.dart';

/// Form tambah/edit catatan kehadiran untuk Portal Admin BPH.
class AttendanceFormScreen extends StatefulWidget {
  final AttendanceModel? attendance;
  final ApiService? apiService;

  const AttendanceFormScreen({super.key, this.attendance, this.apiService});

  @override
  State<AttendanceFormScreen> createState() => _AttendanceFormScreenState();
}

class _AttendanceFormScreenState extends State<AttendanceFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ApiService _apiService = widget.apiService ?? ApiService();

  late final TextEditingController _nameController;
  late final TextEditingController _campusController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _notesController;

  late final List<String> _eventOptions;
  String _division = 'Internal';
  String? _selectedEvent;
  String? _selectedStatus;
  String? _photoPath;
  bool _isSaving = false;

  bool get _isEditMode => widget.attendance != null;

  String get _notesHint => switch (_selectedStatus) {
    'Izin' => 'Tuliskan alasan izin (misal: ada jadwal kuliah/ujian)...',
    'Menyusul' => 'Tuliskan alasan & perkiraan jam tiba...',
    _ => 'Catatan tambahan (opsional)...',
  };

  @override
  void initState() {
    super.initState();
    final data = widget.attendance;

    _nameController = TextEditingController(text: data?.name ?? '');
    _campusController = TextEditingController(text: data?.campus ?? '');
    _whatsappController = TextEditingController(text: data?.whatsapp ?? '');
    _notesController = TextEditingController(text: data?.notes ?? '');
    _photoPath = data?.photoPath;

    _division = (data?.division != null && kDivisions.contains(data!.division))
        ? data.division
        : kDivisions.first;

    final savedStatus = data?.status;
    _selectedStatus = savedStatus == null
        ? null
        : normalizeAttendanceStatus(savedStatus);
    if (_selectedStatus != null && !kStatusOptions.contains(_selectedStatus)) {
      _selectedStatus = kStatusOptions.first;
    }

    _selectedEvent = data?.eventName;
    _eventOptions = List<String>.of(kEventCategories);
    final savedEvent = data?.eventName;
    if (savedEvent != null &&
        savedEvent.isNotEmpty &&
        !_eventOptions.contains(savedEvent)) {
      _eventOptions.add(savedEvent);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _campusController.dispose();
    _whatsappController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Nama pelayan wajib diisi.';
    if (text.length < 3) return 'Nama pelayan minimal 3 karakter.';
    return null;
  }

  String? _validateCampus(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Asal kampus wajib diisi.';
    return null;
  }

  String? _validateWhatsapp(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Nomor WhatsApp wajib diisi.';
    if (!RegExp(r'^[0-9+]+$').hasMatch(text)) {
      return 'Nomor WhatsApp hanya boleh angka (boleh diawali +).';
    }
    final digits = text.replaceAll('+', '');
    if (digits.length < 9 || digits.length > 15) {
      return 'Nomor WhatsApp harus 9-15 digit.';
    }
    return null;
  }

  Future<void> _submitForm() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showSnackBar('Periksa kembali isian form Anda.', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    final payload = AttendanceModel(
      id: widget.attendance?.id,
      officerId: widget.attendance?.officerId,
      name: _nameController.text.trim(),
      division: _division,
      campus: _campusController.text.trim(),
      whatsapp: _whatsappController.text.trim(),
      eventName: _selectedEvent ?? _eventOptions.first,
      status: _selectedStatus ?? kStatusOptions.first,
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
        _isEditMode
            ? 'Kehadiran ${saved.name} berhasil diperbarui.'
            : 'Kehadiran ${saved.name} berhasil ditambahkan.',
      );
      Navigator.of(context).pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar(error.message, isError: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar('Gagal menyimpan data: $error', isError: true);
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
          duration: Duration(seconds: isError ? 5 : 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Edit Kehadiran' : 'Tambah Kehadiran',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: SizedBox(
              width: double.infinity,
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildModeBanner(),
                      const SizedBox(height: 16),
                      _buildSectionLabel('Data Pelayan'),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        validator: _validateName,
                        decoration: _inputDecoration(
                          label: 'Nama Pelayan *',
                          hint: 'Contoh: Yohanes Sitorus',
                          icon: Icons.person_outline,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _division,
                        isExpanded: true,
                        decoration: _inputDecoration(
                          label: 'Divisi *',
                          hint: 'Pilih divisi pelayan',
                          icon: Icons.account_tree_outlined,
                        ),
                        items: kDivisions
                            .map(
                              (division) => DropdownMenuItem<String>(
                                value: division,
                                child: Text(division),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _division = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _campusController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        validator: _validateCampus,
                        decoration: _inputDecoration(
                          label: 'Asal Kampus *',
                          hint: 'Contoh: Matana University',
                          icon: Icons.school_outlined,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _whatsappController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                          LengthLimitingTextInputFormatter(16),
                        ],
                        validator: _validateWhatsapp,
                        decoration: _inputDecoration(
                          label: 'Nomor WhatsApp *',
                          hint: 'Contoh: 081234567890',
                          icon: Icons.chat_outlined,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildSectionLabel('Detail Kegiatan'),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedEvent,
                        isExpanded: true,
                        decoration: _inputDecoration(
                          label: 'Nama Kegiatan *',
                          hint: 'Pilih kegiatan PCM',
                          icon: Icons.event_outlined,
                        ),
                        items: _eventOptions
                            .map(
                              (event) => DropdownMenuItem<String>(
                                value: event,
                                child: Text(
                                  event,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _selectedEvent = value),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Nama kegiatan wajib dipilih.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: const Key('status-field'),
                        initialValue: _selectedStatus,
                        isExpanded: true,
                        decoration: _inputDecoration(
                          label: 'Status Kehadiran *',
                          hint: 'Pilih status kehadiran',
                          icon: Icons.fact_check_outlined,
                        ),
                        items: kStatusOptions
                            .map(
                              (status) => DropdownMenuItem<String>(
                                value: status,
                                child: Row(
                                  children: <Widget>[
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: StatusStyle.foreground(status),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(status),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _selectedStatus = value),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Status kehadiran wajib dipilih.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('notes-field'),
                        controller: _notesController,
                        minLines: 3,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        decoration:
                            _inputDecoration(
                              label: 'Catatan (Opsional)',
                              hint: _notesHint,
                              icon: Icons.sticky_note_2_outlined,
                            ).copyWith(
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                            ),
                      ),
                      const SizedBox(height: 20),
                      _buildSectionLabel('Bukti Foto Kehadiran (Opsional)'),
                      const SizedBox(height: 10),
                      AttendancePhotoField(
                        initialValue: _photoPath,
                        onChanged: (value) =>
                            setState(() => _photoPath = value),
                      ),
                      const SizedBox(height: 26),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : _submitForm,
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
                                  _isEditMode
                                      ? Icons.save_outlined
                                      : Icons.add_task,
                                ),
                          label: Text(
                            _isSaving
                                ? 'Menyimpan...'
                                : (_isEditMode
                                      ? 'Simpan Perubahan'
                                      : 'Simpan Kehadiran'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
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
      ),
    );
  }

  Widget _buildModeBanner() {
    final isEdit = _isEditMode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isEdit ? AppColors.izinBg : AppColors.hadirBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isEdit ? AppColors.izin : AppColors.hadir,
          width: 1.2,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isEdit ? Icons.edit_note : Icons.person_add_alt_1,
            size: 18,
            color: isEdit ? AppColors.izin : AppColors.hadir,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isEdit
                  ? 'Mode Edit • data dikirim dengan PUT ke server'
                  : 'Mode Tambah • data baru dikirim dengan POST',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isEdit ? AppColors.izin : AppColors.hadir,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w800,
      color: AppColors.ink,
      letterSpacing: 0.1,
    ),
  );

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
