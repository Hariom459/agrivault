import 'dart:math' as math;
import 'package:agrivault/utils/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A compact, grain-themed loading widget with golden wheat kernels that
/// appear sequentially and gently rotate while records refresh.
class GrainRefreshLoader extends StatefulWidget {
  final String message;

  const GrainRefreshLoader({
    super.key,
    this.message = 'Updating records...',
  });

  @override
  State<GrainRefreshLoader> createState() => _GrainRefreshLoaderState();
}

class _GrainRefreshLoaderState extends State<GrainRefreshLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: theme.cardColor.withValues(alpha: isDark ? 0.94 : 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: kPrimary.withValues(alpha: isDark ? 0.35 : 0.28),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: isDark ? 0.16 : 0.20),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          if (!isDark) kShadowMd,
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _GrainClusterPainter(progress: _controller.value),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.message,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.80),
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// A subtle overlay displaying [GrainRefreshLoader] when [visible] is true.
class GrainRefreshOverlay extends StatelessWidget {
  final bool visible;
  final String message;

  const GrainRefreshOverlay({
    super.key,
    required this.visible,
    this.message = 'Updating records...',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: Container(
          color: (isDark ? Colors.black : const Color(0xFFF8F9FA))
              .withValues(alpha: 0.55),
          alignment: Alignment.center,
          child: AnimatedScale(
            scale: visible ? 1.0 : 0.92,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: GrainRefreshLoader(message: message),
          ),
        ),
      ),
    );
  }
}

class _GrainClusterPainter extends CustomPainter {
  final double progress;

  _GrainClusterPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const grainCount = 4;
    final orbitRadius = size.width * 0.23;
    final globalRotation = progress * 2 * math.pi;

    // Subtle warm halo ring
    final ringPaint = Paint()
      ..color = kPrimary.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, orbitRadius + 8, ringPaint);

    for (var i = 0; i < grainCount; i++) {
      // Staggered phase so kernels appear one after another while rotating
      final phase = (progress - (i * 0.14)) % 1.0;
      final appear = _appearCurve(phase);
      final angle = globalRotation + (i * (2 * math.pi / grainCount));

      final dx = center.dx + math.cos(angle) * orbitRadius;
      final dy = center.dy + math.sin(angle) * orbitRadius;

      canvas.save();
      canvas.translate(dx, dy);
      // Orient each grain tangent to the orbit + gentle spin
      canvas.rotate(angle + math.pi / 4 + (progress * math.pi));
      final scale = 0.55 + 0.45 * appear;
      canvas.scale(scale);

      _drawGrainKernel(canvas, opacity: (0.35 + 0.65 * appear).clamp(0.0, 1.0));
      canvas.restore();
    }
  }

  double _appearCurve(double t) {
    if (t < 0.35) {
      return Curves.easeOutCubic.transform((t / 0.35).clamp(0.0, 1.0));
    }
    if (t < 0.80) {
      return 1.0;
    }
    return 1.0 - Curves.easeIn.transform(((t - 0.80) / 0.20).clamp(0.0, 1.0)) * 0.4;
  }

  void _drawGrainKernel(Canvas canvas, {required double opacity}) {
    const w = 9.0;
    const h = 15.0;

    final kernelPath = Path()
      ..moveTo(0, -h / 2)
      ..quadraticBezierTo(w, -h * 0.1, 0, h / 2)
      ..quadraticBezierTo(-w, -h * 0.1, 0, -h / 2)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          kPrimary.withValues(alpha: opacity),
          kPrimaryDeep.withValues(alpha: opacity),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(const Rect.fromLTWH(-w, -h / 2, w * 2, h));

    canvas.drawPath(kernelPath, fillPaint);

    // Center crease line typical of a wheat/grain kernel
    final creasePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      const Offset(0, -h * 0.28),
      const Offset(0, h * 0.28),
      creasePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GrainClusterPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
