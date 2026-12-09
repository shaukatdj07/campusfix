import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'animated_count.dart';

class DonutSegment {
  const DonutSegment({required this.value, required this.color});

  final double value;
  final Color color;
}

/// Ring chart with the total in the middle. The ring sweeps in when it first
/// appears and whenever the numbers change.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.segments,
    required this.centerLabel,
    this.size = 190,
  });

  final List<DonutSegment> segments;
  final String centerLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = segments.fold<double>(0, (sum, s) => sum + s.value);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => CustomPaint(
              size: Size.square(size),
              painter: _DonutPainter(segments, progress),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedCount(
                value: total.round(),
                style: theme.textTheme.headlineLarge,
              ),
              Text(centerLabel, style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.segments, this.progress);

  final List<DonutSegment> segments;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 22.0;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    final total = segments.fold<double>(0, (sum, s) => sum + s.value);
    if (total <= 0) {
      paint.color = AppColors.secondary;
      canvas.drawArc(rect, 0, math.pi * 2, false, paint);
      return;
    }

    final active = segments.where((s) => s.value > 0).toList();
    final gap = active.length > 1 ? 0.05 : 0.0;
    var start = -math.pi / 2;
    for (final s in active) {
      final sweep = (s.value / total) * math.pi * 2;
      final drawn = math.max(0.0, (sweep - gap) * progress);
      paint.color = s.color;
      canvas.drawArc(rect, start + gap / 2, drawn, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.segments != segments;
}
