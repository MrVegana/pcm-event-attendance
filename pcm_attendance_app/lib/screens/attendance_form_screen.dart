import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/attendance_model.dart';
import '../services/api_service.dart';
import '../widgets/status_badge.dart';

/// Satu halaman form fleksibel untuk dua mode:
///
/// * **Mode Tambah** - dibuka tanpa `arguments`, menyimpan lewat `POST`.
/// * **Mode Edit**   - dibuka dengan `arguments: AttendanceModel`,
///   seluruh `TextEditingController` diisi nilai awal, lalu `PUT`.
///
/// Setelah berhasil menyimpan, form menampilkan `SnackBar` dan
/// mengembalikan `AttendanceModel` hasil simpan ke layar pemanggil.
class AttendanceFormScreen extends StatefulWidget {
  final AttendanceModel? attendance;

  /// Opsional: dipakai untuk menyuntikkan service tiruan saat pengujian.
  final ApiService? apiService;

  const AttendanceFormScreen({super.key, this.attendance, this.apiService});

  @override
  State<AttendanceFormScreen> createState() => _AttendanceFormScreenState();
}

class _AttendanceFormScreenState extends State<AttendanceFormScreen> {
  // =========================================================================
  // KONFIGURASI & CONTROLLER
  // =========================================================================
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ApiService _apiService = widget.apiService ?? ApiService();
  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _universityController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _notesController;

  /// Opsi dropdown event: daftar resmi PCM + event lama saat mode Edit.
  late final List<String> _eventOptions;

  String? _selectedEvent;
  String? _selectedStatus;
  String? _photoPath;

  /// Byte foto yang baru dipilih, dipakai untuk pratinjau instan
  /// (kompatibel Android, iOS, desktop, maupun web).
  Uint8List? _pickedPhotoBytes;

  bool _isSaving = false;
  bool _isPickingPhoto = false;

  bool get _isEditMode => widget.attendance != null;

  @override
  void initState() {
    super.initState();
    final data = widget.attendance;

    _nameController = TextEditingController(text: data?.participantName ?? '');
    _universityController = TextEditingController(text: data?.university ?? '');
    _whatsappController = TextEditingController(
      text: data?.whatsappNumber ?? '',
    );
    _notesController = TextEditingController(text: data?.notes ?? '');

    _selectedEvent = data?.eventName;
    final savedStatus = data?.attendanceStatus;
    _selectedStatus = savedStatus == null
        ? null
        : normalizeAttendanceStatus(savedStatus);
    _photoPath = data?.photoPath;

    // Mulai dari daftar event resmi PCM Jakarta.
    _eventOptions = List<String>.of(kEventOptions);

    // Mode Edit bisa membawa nama event lama yang belum ada di list.
    // Tambahkan ke opsi agar DropdownButton tidak gagal menemukan value.
    final savedEvent = data?.eventName;
    if (savedEvent != null &&
        savedEvent.isNotEmpty &&
        !_eventOptions.contains(savedEvent)) {
      _eventOptions.add(savedEvent);
    }

    if (_selectedStatus != null && !kStatusOptions.contains(_selectedStatus)) {
      _selectedStatus = kStatusOptions.first;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _universityController.dispose();
    _whatsappController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // =========================================================================
  // VALIDATOR
  // =========================================================================
  String? _validateName(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Nama peserta wajib diisi.';
    if (text.length < 3) return 'Nama peserta minimal 3 karakter.';
    return null;
  }

  String? _validateUniversity(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Asal kampus wajib diisi.';
    if (text.length < 2) return 'Nama kampus minimal 2 karakter.';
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

  // =========================================================================
  // FOTO BUKTI KEHADIRAN
  // =========================================================================
  Future<void> _pickPhoto(ImageSource source) async {
    setState(() => _isPickingPhoto = true);
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1600,
      );
      if (picked == null) {
        if (mounted) setState(() => _isPickingPhoto = false);
        return;
      }

      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        // Backend hanya menyimpan path/lokasi string foto dokumentasi.
        _photoPath = picked.path;
        _pickedPhotoBytes = bytes;
        _isPickingPhoto = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isPickingPhoto = false);
      _showSnackBar('Gagal mengambil foto: $error', isError: true);
    }
  }

  Future<void> _showPhotoSourceSheet() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Foto Bukti Kehadiran',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil dari Kamera'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (source != null) {
      await _pickPhoto(source);
    }
  }

  void _removePhoto() {
    setState(() {
      _photoPath = null;
      _pickedPhotoBytes = null;
    });
  }

  // =========================================================================
  // SIMPAN DATA (POST / PUT)
  // =========================================================================
  Future<void> _submitForm() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      _showSnackBar('Periksa kembali isian form Anda.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    final payload = AttendanceModel(
      id: widget.attendance?.id,
      participantName: _nameController.text.trim(),
      university: _universityController.text.trim(),
      whatsappNumber: _whatsappController.text.trim(),
      eventName: _selectedEvent ?? kEventOptions.first,
      attendanceStatus: _selectedStatus ?? kStatusOptions.first,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      photoPath: _photoPath,
    );

    try {
      final saved = _isEditMode
          ? await _apiService.updateAttendance(widget.attendance!.id!, payload)
          : await _apiService.createAttendance(payload);

      if (!mounted) return;
      setState(() => _isSaving = false);

      _showSnackBar(
        _isEditMode
            ? 'Data ${saved.participantName} berhasil diperbarui.'
            : 'Data ${saved.participantName} berhasil ditambahkan.',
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
          backgroundColor: isError ? const Color(0xFFB3261E) : AppColors.hadir,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: isError ? 5 : 3),
        ),
      );
  }

  // =========================================================================
  // BUILD
  // =========================================================================
  @override
  Widget build(BuildContext context) {
    final title = _isEditMode ? 'Edit Data Kehadiran' : 'Tambah Kehadiran';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildModeBanner(),
                const SizedBox(height: 16),
                _buildSectionLabel('Data Peserta'),
                const SizedBox(height: 10),
                _buildNameField(),
                const SizedBox(height: 14),
                _buildUniversityField(),
                const SizedBox(height: 14),
                _buildWhatsappField(),
                const SizedBox(height: 20),
                _buildSectionLabel('Detail Kegiatan'),
                const SizedBox(height: 10),
                _buildEventDropdown(),
                const SizedBox(height: 14),
                _buildStatusDropdown(),
                const SizedBox(height: 14),
                _buildNotesField(),
                const SizedBox(height: 20),
                _buildSectionLabel('Foto Bukti Kehadiran (Opsional)'),
                const SizedBox(height: 10),
                _buildPhotoSection(),
                const SizedBox(height: 28),
                _buildSubmitButton(),
                const SizedBox(height: 6),
                const Center(
                  child: Text(
                    'Kolom bertanda * wajib diisi.',
                    style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // BAGIAN-BAGIAN FORM
  // =========================================================================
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
                  ? 'Mode Edit • data akan dikirim dengan PUT ke server'
                  : 'Mode Tambah • data baru akan dikirim dengan POST',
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

  Widget _buildNameField() {
    return TextFormField(
      controller: _nameController,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
      validator: _validateName,
      decoration: _inputDecoration(
        label: 'Nama Peserta *',
        hint: 'Contoh: Yohanes Sitorus',
        icon: Icons.person_outline,
      ),
    );
  }

  Widget _buildUniversityField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextFormField(
          controller: _universityController,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          validator: _validateUniversity,
          decoration: _inputDecoration(
            label: 'Asal Kampus *',
            hint: 'Contoh: Matana University',
            icon: Icons.school_outlined,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 30,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: kUniversitySuggestions.length,
            separatorBuilder: (context, index) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final suggestion = kUniversitySuggestions[index];
              return ActionChip(
                label: Text(suggestion, style: const TextStyle(fontSize: 11)),
                visualDensity: VisualDensity.compact,
                backgroundColor: AppColors.cardSurface,
                side: const BorderSide(color: AppColors.border, width: 1),
                onPressed: () =>
                    setState(() => _universityController.text = suggestion),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWhatsappField() {
    return TextFormField(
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
    );
  }

  Widget _buildEventDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedEvent,
      isExpanded: true,
      decoration: _inputDecoration(
        label: 'Nama Event PCM *',
        hint: 'Pilih kegiatan PCM',
        icon: Icons.event_outlined,
      ),
      items: _eventOptions
          .map(
            (event) => DropdownMenuItem<String>(
              value: event,
              child: Text(event, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (value) => setState(() => _selectedEvent = value),
      validator: (value) =>
          value == null || value.isEmpty ? 'Nama event wajib dipilih.' : null,
    );
  }

  Widget _buildStatusDropdown() {
    return DropdownButtonFormField<String>(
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
      onChanged: (value) => setState(() => _selectedStatus = value),
      validator: (value) => value == null || value.isEmpty
          ? 'Status kehadiran wajib dipilih.'
          : null,
    );
  }

  Widget _buildNotesField() {
    return TextFormField(
      controller: _notesController,
      minLines: 3,
      maxLines: 5,
      textCapitalization: TextCapitalization.sentences,
      decoration: _inputDecoration(
        label: 'Catatan (Opsional)',
        hint: 'Contoh: datang bersama tim kampus, izin karena ujian, dll.',
        icon: Icons.sticky_note_2_outlined,
      ),
    );
  }

  Widget _buildPhotoSection() {
    final hasPhoto = _pickedPhotoBytes != null || (_photoPath ?? '').isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (hasPhoto) ...<Widget>[
            _buildPhotoPreview(),
            const SizedBox(height: 10),
            Text(
              _photoPath ?? '-',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.muted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isPickingPhoto ? null : _showPhotoSourceSheet,
                  icon: _isPickingPhoto
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          hasPhoto
                              ? Icons.hide_image_outlined
                              : Icons.add_a_photo_outlined,
                          size: 18,
                        ),
                  label: Text(hasPhoto ? 'Ganti Foto' : 'Pilih Foto'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(
                      color: AppColors.primary,
                      width: 1.2,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (hasPhoto) ...<Widget>[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _removePhoto,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus Foto'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB3261E),
                      side: const BorderSide(
                        color: Color(0xFFB3261E),
                        width: 1.2,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Foto hanya menyimpan lokasi file di perangkat (photo_path).',
            style: TextStyle(fontSize: 10.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  /// Pratinjau foto: `Image.memory` untuk foto baru dari kamera/galeri,
  /// atau kartu informasi lokasi file jika hanya tersedia `photo_path`.
  Widget _buildPhotoPreview() {
    final bytes = _pickedPhotoBytes;

    return Container(
      height: 180,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: bytes != null
          ? Image.memory(bytes, fit: BoxFit.cover)
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(
                  Icons.image_outlined,
                  size: 34,
                  color: AppColors.muted,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Foto tersimpan di perangkat',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    _photoPath ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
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
            : Icon(_isEditMode ? Icons.save_outlined : Icons.add_task),
        label: Text(
          _isSaving
              ? 'Menyimpan...'
              : (_isEditMode ? 'Simpan Perubahan' : 'Simpan Kehadiran'),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.primaryDark, width: 1.2),
          ),
        ),
      ),
    );
  }

  /// Dekorasi input seragam: border tipis tegas, label mengambang.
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
      errorBorder: border(const Color(0xFFB3261E), 1.2),
      focusedErrorBorder: border(const Color(0xFFB3261E), 1.6),
      errorStyle: const TextStyle(fontSize: 11.5),
    );
  }
}
