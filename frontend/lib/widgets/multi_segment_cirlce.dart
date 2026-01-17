import 'package:flutter/material.dart';
import '../config/config.dart';
import 'dart:math' as math;

class MultiSegmentCircle extends StatelessWidget {
  final Map<String, double> data;
  final double size;
  final double strokeWidth;

  const MultiSegmentCircle({
    super.key,
    required this.data,
    this.size = 100,
    this.strokeWidth = 10,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _MultiSegmentPainter(data, strokeWidth),
    );
  }
}

class _MultiSegmentPainter extends CustomPainter {
  final Map<String, double> data;
  final double strokeWidth;

  _MultiSegmentPainter(this.data, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    double startAngle = -math.pi / 2;

    for (final entry in data.entries) {
      final sweepAngle = 2 * math.pi * entry.value;
      paint.color = colorForCategory(entry.key);

      canvas.drawArc(
        rect.deflate(strokeWidth / 2),
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
