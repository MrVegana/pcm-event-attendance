import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'status_badge.dart';

/// Menampilkan bukti foto kehadiran secara aman di Web dan Android.
///
/// Mendukung tiga sumber: byte hasil image_picker, data URI base64 dari API,
/// serta URL http/https/blob. Tidak memakai dart:io sehingga aman di Chrome.
class PhotoEvidence extends StatelessWidget {
  final String? photoPath;
  final Uint8List? bytes;
  final double height;
  final BoxFit fit;
  final bool compact;

  const PhotoEvidence({
    super.key,
    this.photoPath,
    this.bytes,
    this.height = 180,
    this.fit = BoxFit.cover,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: _buildImage() ?? _placeholder(),
      ),
    );
  }

  Widget? _buildImage() {
    final pickedBytes = bytes;
    if (pickedBytes != null && pickedBytes.isNotEmpty) {
      return Image.memory(
        pickedBytes,
        fit: fit,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      );
    }

    final path = (photoPath ?? '').trim();
    if (path.isEmpty) return null;

    if (path.startsWith('data:image')) {
      final commaIndex = path.indexOf(',');
      if (commaIndex == -1) return null;
      try {
        final data = base64Decode(path.substring(commaIndex + 1));
        return Image.memory(
          data,
          fit: fit,
          width: double.infinity,
          errorBuilder: (context, error, stackTrace) => _placeholder(),
        );
      } catch (_) {
        return null;
      }
    }

    final uri = Uri.tryParse(path);
    if (uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https' ||
            uri.scheme == 'blob')) {
      return Image.network(
        path,
        fit: fit,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      );
    }

    return null;
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.netralBg,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.image_not_supported_outlined,
            size: compact ? 22 : 34,
            color: AppColors.muted,
          ),
          if (!compact) ...<Widget>[
            const SizedBox(height: 8),
            const Text(
              'Bukti foto belum tersedia',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}
