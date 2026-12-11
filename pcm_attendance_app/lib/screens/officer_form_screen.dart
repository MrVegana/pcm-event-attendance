import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/attendance_model.dart';
import '../models/officer_model.dart';
import '../services/api_service.dart';
import '../widgets/status_badge.dart';

/// Form tambah pelayan baru untuk Portal Admin BPH.
class OfficerFormScreen extends StatefulWidget {
  final ApiService? apiService;

  const OfficerFormScreen({super.key, this.apiService});

  @override
  State<OfficerFormScreen> createState() => _OfficerFormScreenState();
}

class _OfficerFormScreenState extends State<OfficerFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ApiService _apiService = widget.apiService ?? ApiService();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _campusController = TextEditingController();
  final TextEditingController _whatsappController = TextEditingController();

  String _division = kDivisions.first;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _campusController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showSnackBar('Periksa kembali isian form Anda.', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    final payload = OfficerModel(
      name: _nameController.text.trim(),
      division: _division,
      campus: _campusController.text.trim(),
      whatsapp: _whatsappController.text.trim(),
    );

    try {
      final saved = await _apiService.createOfficer(payload);
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar('Pelayan ${saved.name} berhasil ditambahkan.');
      Navigator.of(context).pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar(error.message, isError: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar('Gagal menambah pelayan: $error', isError: true);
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
        title: const Text(
          'Tambah Pelayan',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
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
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) return 'Nama pelayan wajib diisi.';
                    if (text.length < 3) return 'Nama minimal 3 karakter.';
                    return null;
                  },
                  decoration: _inputDecoration(
                    label: 'Nama Lengkap *',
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
                    hint: 'Pilih divisi',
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
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Asal kampus wajib diisi.'
                      : null,
                  decoration: _inputDecoration(
                    label: 'Asal Kampus *',
                    hint: 'Contoh: UPH',
                    icon: Icons.school_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _whatsappController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                    LengthLimitingTextInputFormatter(16),
                  ],
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) return 'Nomor WhatsApp wajib diisi.';
                    if (!RegExp(r'^[0-9+]+$').hasMatch(text)) {
                      return 'Nomor hanya boleh angka (boleh diawali +).';
                    }
                    final digits = text.replaceAll('+', '');
                    if (digits.length < 9 || digits.length > 15) {
                      return 'Nomor WhatsApp harus 9-15 digit.';
                    }
                    return null;
                  },
                  decoration: _inputDecoration(
                    label: 'Nomor WhatsApp *',
                    hint: 'Contoh: 081234567890',
                    icon: Icons.chat_outlined,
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
                      : const Icon(Icons.person_add_alt_1),
                  label: Text(
                    _isSaving ? 'Menyimpan...' : 'Simpan Pelayan',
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
