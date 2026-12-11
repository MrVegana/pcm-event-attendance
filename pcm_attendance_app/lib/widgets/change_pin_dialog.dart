import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/officer_model.dart';
import '../services/api_service.dart';
import 'status_badge.dart';

/// Membuka dialog Ganti PIN untuk officer yang sedang login.
Future<bool?> showChangePinDialog({
  required BuildContext context,
  required OfficerModel officer,
  required ApiService apiService,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) =>
        _ChangePinDialog(officer: officer, apiService: apiService),
  );
}

class _ChangePinDialog extends StatefulWidget {
  final OfficerModel officer;
  final ApiService apiService;

  const _ChangePinDialog({required this.officer, required this.apiService});

  @override
  State<_ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends State<_ChangePinDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _oldPinController = TextEditingController();
  final TextEditingController _newPinController = TextEditingController();

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _oldPinController.dispose();
    _newPinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.apiService.updateOfficerPin(
        officerId: widget.officer.id!,
        oldPin: _oldPinController.text.trim(),
        newPin: _newPinController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Gagal mengganti PIN: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: kTegasBorder,
      ),
      title: const Text(
        'Ganti PIN Officer',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Perbarui PIN untuk ${widget.officer.name}.',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              _buildPinField(
                key: const Key('old-pin-field'),
                controller: _oldPinController,
                label: 'PIN Lama',
                obscure: _obscureOld,
                onToggle: () => setState(() => _obscureOld = !_obscureOld),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'PIN lama wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 10),
              _buildPinField(
                key: const Key('new-pin-field'),
                controller: _newPinController,
                label: 'PIN Baru',
                obscure: _obscureNew,
                onToggle: () => setState(() => _obscureNew = !_obscureNew),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) return 'PIN baru wajib diisi.';
                  if (text.length < 4) return 'PIN baru minimal 4 digit.';
                  if (!RegExp(r'^\d+$').hasMatch(text)) {
                    return 'PIN baru harus berupa angka.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 6),
              const Text(
                'PIN minimal 4 digit angka.',
                style: TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
              if (_errorMessage != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton.icon(
          key: const Key('save-pin-button'),
          onPressed: _isSaving ? null : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_outlined, size: 18),
          label: Text(_isSaving ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }

  Widget _buildPinField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      obscureText: obscure,
      keyboardType: TextInputType.number,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(12),
      ],
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.password_outlined, size: 19),
        suffixIcon: IconButton(
          tooltip: obscure ? 'Tampilkan PIN' : 'Sembunyikan PIN',
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 19,
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: AppColors.cardSurface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: kTegasBorder,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: kTegasBorder,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.6),
        ),
        errorStyle: const TextStyle(fontSize: 11),
      ),
    );
  }
}
