import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class LinePoint {
  const LinePoint(this.label, this.value);

  final String label;
  final int value;
}

/// A small trend line with a soft fill and labels along the bottom. The line
/// grows from the baseline when it first appears.
class LineChart extends StatelessWidget {
  const LineChart({super.key, required this.points, this.height = 170});

  final List<LinePoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: points.map((p) => '${p.label}: ${p.value}').join(', '),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => CustomPaint(
          size: Size(double.infinity, height),
          painter: _LinePainter(points, progress),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.points, this.progress);

  final List<LinePoint> points;
  final double progress;

  static const double _labelArea = 26;
  static const double _pad = 14;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final chartHeight = size.height - _labelArea;
    final maxValue = math.max(1, points.map((p) => p.value).reduce(math.max));
    final stepX = (size.width - _pad * 2) / (points.length - 1);

    Offset at(int i) => Offset(
          _pad + stepX * i,
          chartHeight -
              (points[i].value / maxValue) * (chartHeight - 12) * progress -
              4,
        );

    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = chartHeight * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < points.length; i++) {
      final prev = at(i - 1);
      final cur = at(i);
      final midX = (prev.dx + cur.dx) / 2;
      line.cubicTo(midX, prev.dy, midX, cur.dy, cur.dx, cur.dy);
    }

    final fill = Path.from(line)
      ..lineTo(at(points.length - 1).dx, chartHeight)
      ..lineTo(at(0).dx, chartHeight)
      ..close();
    canvas.drawPath(fill, Paint()..color = const Color(0x1A1B4DDB));

    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < points.length; i++) {
      final p = at(i);
      canvas.drawCircle(p, 5, Paint()..color = AppColors.surface);
      canvas.drawCircle(
        p,
        5,
        Paint()
          ..color = AppColors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );

      final text = TextPainter(
        text: TextSpan(
          text: points[i].label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(p.dx - text.width / 2, chartHeight + 8));
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress || old.points != points;
}
