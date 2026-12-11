import 'package:flutter/material.dart';

import 'status_badge.dart';

/// Badge logo resmi PCM Jakarta untuk header aplikasi.
///
/// Memuat `assets/images/pcm_logo.png` di dalam container putih bersudut
/// membulat. Jika aset belum tersedia/terbaca, [errorBuilder] menampilkan
/// perisai gradien biru-ungu-merah sebagai fallback yang tetap on-brand.
class PcmLogoBadge extends StatelessWidget {
  /// Ukuran sisi badge (container), logo menyesuaikan di dalamnya.
  final double size;

  const PcmLogoBadge({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.28);

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.7),
          width: 1,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.pcmNavyDark.withValues(alpha: 0.3),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: Image.asset(
        'assets/images/pcm_logo.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) =>
            _ShieldGradientFallback(size: size),
      ),
    );
  }
}

/// Fallback perisai gradien biru-ungu-merah saat aset logo tidak terbaca.
class _ShieldGradientFallback extends StatelessWidget {
  final double size;

  const _ShieldGradientFallback({required this.size});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        CustomPaint(painter: _ShieldPainter()),
        Align(
          alignment: const Alignment(0, -0.2),
          child: FractionallySizedBox(
            widthFactor: 0.62,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'PCM',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shield = Path()
      ..moveTo(w * 0.16, h * 0.36)
      ..cubicTo(w * 0.16, h * 0.16, w * 0.3, h * 0.08, w * 0.5, h * 0.08)
      ..cubicTo(w * 0.7, h * 0.08, w * 0.84, h * 0.16, w * 0.84, h * 0.36)
      ..lineTo(w * 0.84, h * 0.58)
      ..cubicTo(w * 0.84, h * 0.74, w * 0.69, h * 0.85, w * 0.5, h * 0.92)
      ..cubicTo(w * 0.31, h * 0.85, w * 0.16, h * 0.74, w * 0.16, h * 0.58)
      ..close();

    final fill = Paint()
      ..shader = const LinearGradient(
        colors: <Color>[
          AppColors.pcmBlue,
          AppColors.pcmPurple,
          AppColors.pcmRed,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..color = Colors.white;

    canvas.drawPath(shield, fill);
    canvas.drawPath(shield, outline);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
