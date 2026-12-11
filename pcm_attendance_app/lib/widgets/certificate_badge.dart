import 'package:flutter/material.dart';

import 'status_badge.dart';

/// Badge kelayakan sertifikat berdasarkan persentase kehadiran.
class CertificateBadge extends StatelessWidget {
  final bool eligible;
  final bool compact;

  const CertificateBadge({
    super.key,
    required this.eligible,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = eligible ? AppColors.hadir : AppColors.menyusul;
    final background = eligible ? AppColors.hadirBg : AppColors.menyusulBg;
    final label = eligible ? 'Layak Sertifikat' : 'Belum Memenuhi';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: foreground.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            eligible
                ? Icons.workspace_premium_outlined
                : Icons.pending_outlined,
            size: compact ? 13 : 15,
            color: foreground,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 10.5 : 12,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}
