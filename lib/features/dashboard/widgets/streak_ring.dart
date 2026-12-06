import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class StreakRing extends StatelessWidget {
  const StreakRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 240,
    this.startColor = GtdColors.textPrimary,
    this.endColor = GtdColors.accent,
    this.showAmbientGlow = true,
  });

  final double progress;
  final Widget child;
  final double size;
  final Color startColor;
  final Color endColor;
  final bool showAmbientGlow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showAmbientGlow)
            Container(
              width: size * 0.92,
              height: size * 0.92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    endColor.withValues(alpha: 0.14),
                    endColor.withValues(alpha: 0.03),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          CustomPaint(
            size: Size.square(size),
            painter: _LuxuryArcPainter(
              progress: progress,
              startColor: startColor,
              endColor: endColor,
            ),
            child: Center(child: child),
          ),
        ],
      ),
    );
  }
}

class _LuxuryArcPainter extends CustomPainter {
  _LuxuryArcPainter({
    required this.progress,
    required this.startColor,
    required this.endColor,
  });

  final double progress;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 12;
    const strokeWidth = 5.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Hairline outer tick track
    final trackPaint = Paint()
      ..color = GtdColors.borderSubtle
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Subtle inner orbital line
    final innerPaint = Paint()
      ..color = const Color(0x0AFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, radius - 16, innerPaint);

    final clamped = progress.clamp(0.015, 1.0);
    final sweep = clamped * 2 * math.pi;

    // Soft ambient bloom under arc
    final glowPaint = Paint()
      ..color = endColor.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 8
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, glowPaint);

    // Precision gradient arc
    final arcPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [startColor, endColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);

    // Luminous tip dot
    final tipAngle = -math.pi / 2 + sweep;
    final tipOffset = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    final tipPaint = Paint()..color = GtdColors.textPrimary;
    canvas.drawCircle(tipOffset, 3.2, tipPaint);
  }

  @override
  bool shouldRepaint(covariant _LuxuryArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.startColor != startColor ||
        oldDelegate.endColor != endColor;
  }
}
