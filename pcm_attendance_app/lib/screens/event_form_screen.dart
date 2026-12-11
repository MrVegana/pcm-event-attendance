import 'package:flutter/material.dart';

import '../models/attendance_model.dart';
import '../models/event_model.dart';
import '../services/api_service.dart';
import '../widgets/status_badge.dart';

/// Form tambah/edit kegiatan PCM untuk Portal Admin BPH.
class EventFormScreen extends StatefulWidget {
  final EventModel? event;
  final ApiService? apiService;

  const EventFormScreen({super.key, this.event, this.apiService});

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ApiService _apiService = widget.apiService ?? ApiService();

  late final TextEditingController _titleController;
  late final TextEditingController _dateController;
  late final TextEditingController _locationController;
  late final TextEditingController _descriptionController;

  late String _category;
  DateTime? _selectedDate;
  bool _isSaving = false;

  bool get _isEditMode => widget.event != null;

  @override
  void initState() {
    super.initState();
    final data = widget.event;
    _titleController = TextEditingController(text: data?.title ?? '');
    _dateController = TextEditingController(text: data?.eventDate ?? '');
    _locationController = TextEditingController(text: data?.location ?? '');
    _descriptionController = TextEditingController(
      text: data?.description ?? '',
    );

    _category =
        (data?.category != null && kEventCategories.contains(data!.category))
        ? data.category
        : kEventCategories.first;
    _selectedDate = DateTime.tryParse(data?.eventDate ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _selectedDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 3),
      helpText: 'Pilih tanggal kegiatan',
    );
    if (picked == null) return;

    final iso =
        '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      _selectedDate = picked;
      _dateController.text = iso;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showSnackBar('Periksa kembali isian form Anda.', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    final payload = EventModel(
      id: widget.event?.id,
      title: _titleController.text.trim(),
      category: _category,
      eventDate: _dateController.text.trim(),
      location: _locationController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
    );

    try {
      final saved = _isEditMode
          ? await _apiService.updateEvent(widget.event!.id!, payload)
          : await _apiService.createEvent(payload);

      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar(
        _isEditMode
            ? 'Kegiatan ${saved.title} berhasil diperbarui.'
            : 'Kegiatan ${saved.title} berhasil ditambahkan.',
      );
      Navigator.of(context).pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar(error.message, isError: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar('Gagal menyimpan kegiatan: $error', isError: true);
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
          _isEditMode ? 'Edit Kegiatan' : 'Tambah Kegiatan',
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
                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Judul kegiatan wajib diisi.'
                      : null,
                  decoration: _inputDecoration(
                    label: 'Judul Kegiatan *',
                    hint: 'Contoh: Offline Service Desember',
                    icon: Icons.title_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: _inputDecoration(
                    label: 'Jenis Kegiatan *',
                    hint: 'Pilih kategori kegiatan',
                    icon: Icons.category_outlined,
                  ),
                  items: kEventCategories
                      .map(
                        (category) => DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _dateController,
                  readOnly: true,
                  onTap: _pickDate,
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Tanggal kegiatan wajib diisi.'
                      : null,
                  decoration:
                      _inputDecoration(
                        label: 'Tanggal Kegiatan *',
                        hint: 'Pilih tanggal',
                        icon: Icons.calendar_month_outlined,
                      ).copyWith(
                        suffixIcon: const Icon(Icons.event_available_outlined),
                      ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Lokasi kegiatan wajib diisi.'
                      : null,
                  decoration: _inputDecoration(
                    label: 'Lokasi *',
                    hint: 'Contoh: GKI Kwitang, Jakarta Pusat',
                    icon: Icons.place_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _inputDecoration(
                    label: 'Deskripsi (Opsional)',
                    hint: 'Tambahkan keterangan singkat kegiatan',
                    icon: Icons.notes_outlined,
                  ),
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
                        : (_isEditMode
                              ? 'Simpan Perubahan'
                              : 'Simpan Kegiatan'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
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
