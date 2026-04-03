// lib/presentation/widgets/charts/budget_ring_chart.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/app_utils.dart';

/// Circular progress ring showing budget utilization.
/// Draws using CustomPainter for full control.
class BudgetRingChart extends StatelessWidget {
  final double spent;
  final double budget;
  final double size;

  const BudgetRingChart({
    super.key,
    required this.spent,
    required this.budget,
    this.size = 80,
  });

  @override
  Widget build(BuildContext context) {
    final pct = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final statusColor = budgetStatusColor(pct);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: pct,
          color: statusColor,
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? AppTheme.darkBorder
              : const Color(0xFFE0E0E0),
          strokeWidth: 8,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(pct * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: size * 0.2,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                  height: 1.1,
                ),
              ),
              Text(
                'used',
                style: TextStyle(
                  fontSize: size * 0.12,
                  color: AppTheme.darkTextSecondary,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color backgroundColor;
  final double strokeWidth;

  const _RingPainter({
    required this.progress,
    required this.color,
    required this.backgroundColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    const startAngle = -math.pi / 2; // Start from top

    // Background ring
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      2 * math.pi,
      false,
      Paint()
        ..color = backgroundColor
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Progress arc
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = color
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}
