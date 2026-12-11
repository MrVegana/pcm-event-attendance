import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'photo_evidence.dart';
import 'status_badge.dart';

/// Field upload bukti foto yang aman untuk Web Chrome maupun Android.
///
/// Foto disimpan sebagai data URI base64 di `photo_path` sehingga dapat
/// ditampilkan kembali lewat [Image.memory] tanpa memakai `dart:io File`.
class AttendancePhotoField extends StatefulWidget {
  final String? initialValue;
  final ValueChanged<String?> onChanged;

  const AttendancePhotoField({
    super.key,
    this.initialValue,
    required this.onChanged,
  });

  @override
  State<AttendancePhotoField> createState() => _AttendancePhotoFieldState();
}

class _AttendancePhotoFieldState extends State<AttendancePhotoField> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _bytes;
  String? _fileName;
  String? _value;
  bool _isPicking = false;

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
    _bytes = _decodeDataUri(widget.initialValue);
    if (_value != null && _value!.isNotEmpty) {
      _fileName = 'Foto bukti tersimpan';
    }
  }

  Uint8List? _decodeDataUri(String? value) {
    final raw = (value ?? '').trim();
    if (!raw.startsWith('data:image')) return null;
    final comma = raw.indexOf(',');
    if (comma == -1) return null;
    try {
      return base64Decode(raw.substring(comma + 1));
    } catch (_) {
      return null;
    }
  }

  String _resolveMimeType(XFile file) {
    final mime = file.mimeType;
    if (mime != null && mime.startsWith('image/')) return mime;
    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  Future<void> _showSourceSheet() async {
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
                  'Bukti Foto Kehadiran',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            if (!kIsWeb)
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

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() => _isPicking = true);
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 55,
        maxWidth: 1200,
      );
      if (picked == null) {
        if (mounted) setState(() => _isPicking = false);
        return;
      }

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) setState(() => _isPicking = false);
        return;
      }

      final dataUri =
          'data:${_resolveMimeType(picked)};base64,${base64Encode(bytes)}';

      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _fileName = picked.name;
        _value = dataUri;
        _isPicking = false;
      });
      widget.onChanged(dataUri);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isPicking = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil foto: $error'),
            backgroundColor: AppColors.danger,
          ),
        );
    }
  }

  void _removePhoto() {
    setState(() {
      _bytes = null;
      _fileName = null;
      _value = null;
    });
    widget.onChanged(null);
  }

  bool get _hasPhoto => _bytes != null || (_value ?? '').isNotEmpty;

  @override
  Widget build(BuildContext context) {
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
          if (_hasPhoto) ...<Widget>[
            PhotoEvidence(photoPath: _value, bytes: _bytes, height: 170),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.insert_drive_file_outlined,
                  size: 13,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _fileName ?? 'Foto bukti tersimpan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isPicking ? null : _showSourceSheet,
                  icon: _isPicking
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _hasPhoto
                              ? Icons.hide_image_outlined
                              : Icons.add_a_photo_outlined,
                          size: 18,
                        ),
                  label: Text(_hasPhoto ? 'Ganti Foto' : 'Pilih Foto'),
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
              if (_hasPhoto) ...<Widget>[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isPicking ? null : _removePhoto,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus Foto'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(
                        color: AppColors.danger,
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
            'Foto disimpan sebagai data gambar di server (aman untuk Web & Android).',
            style: TextStyle(fontSize: 10.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
