import 'package:flutter/material.dart';

import '../models/attendance_model.dart';
import 'photo_evidence.dart';
import 'pill_badge.dart';
import 'status_badge.dart';

/// Kartu ringkas satu catatan kehadiran pelayan.
///
/// Aksi Detail/Edit/Hapus dapat diatur lewat callback. Kartu ini tidak
/// melakukan request sendiri; seluruh operasi API ditangani layar pemanggil.
class AttendanceCard extends StatelessWidget {
  final AttendanceModel attendance;
  final VoidCallback? onDetail;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showPhoto;
  final bool showPhotoStatus;

  const AttendanceCard({
    super.key,
    required this.attendance,
    this.onDetail,
    this.onEdit,
    this.onDelete,
    this.showPhoto = false,
    this.showPhotoStatus = false,
  });

  @override
  Widget build(BuildContext context) {
    final data = attendance;
    final hasPhoto = (data.photoPath ?? '').trim().isNotEmpty;
    final hasActions = onDetail != null || onEdit != null || onDelete != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: kCardRadius,
        side: kTegasBorder,
      ),
      child: InkWell(
        onTap: onDetail,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _InitialAvatar(initials: data.initials),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          data.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.account_tree_outlined,
                              size: 13,
                              color: AppColors.muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${data.division} • ${data.campus}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: data.status),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: <Widget>[
                    _InfoRow(
                      icon: Icons.event_outlined,
                      label: 'Kegiatan',
                      value: data.eventName,
                    ),
                    const SizedBox(height: 6),
                    _InfoRow(
                      icon: Icons.chat_outlined,
                      label: 'WhatsApp',
                      value: data.whatsapp,
                    ),
                  ],
                ),
              ),
              if (showPhotoStatus) ...<Widget>[
                const SizedBox(height: 8),
                PillBadge(
                  label: hasPhoto ? 'Ada Bukti Foto' : 'Tanpa Foto',
                  icon: hasPhoto
                      ? Icons.photo_camera_outlined
                      : Icons.no_photography_outlined,
                  background: hasPhoto ? AppColors.izinBg : AppColors.netralBg,
                  foreground: hasPhoto ? AppColors.izin : AppColors.muted,
                ),
              ],
              if (data.notes.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.sticky_note_2_outlined,
                      size: 13,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        data.notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (showPhoto && hasPhoto) ...<Widget>[
                const SizedBox(height: 10),
                PhotoEvidence(photoPath: data.photoPath, height: 130),
              ],
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  const Icon(Icons.schedule, size: 13, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Input: ${data.formattedCreatedAt}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              if (hasActions) ...<Widget>[
                const Divider(height: 18, thickness: 1),
                Row(
                  children: <Widget>[
                    if (onDetail != null)
                      Expanded(
                        child: TextButton.icon(
                          onPressed: onDetail,
                          icon: const Icon(Icons.visibility_outlined, size: 17),
                          label: const Text('Detail'),
                        ),
                      ),
                    if (onEdit != null)
                      Expanded(
                        child: TextButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Edit'),
                        ),
                      ),
                    if (onDelete != null)
                      Expanded(
                        child: TextButton.icon(
                          onPressed: onDelete,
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
            ],
          ),
        ),
      ),
    );
  }
}

/// Avatar persegi membulat berisi inisial nama pelayan.
class _InitialAvatar extends StatelessWidget {
  final String initials;

  const _InitialAvatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[AppColors.pcmBlue, AppColors.pcmBlueDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.pcmBlueDeep, width: 1.2),
      ),
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 15,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Satu baris label + nilai dengan ikon di kiri.
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 6),
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
