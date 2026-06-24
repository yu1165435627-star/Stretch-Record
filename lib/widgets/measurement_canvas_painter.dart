import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/angle_calculator.dart';
import '../core/utils/coordinate_helper.dart';

class MeasurementCanvasPainter extends CustomPainter {
  MeasurementCanvasPainter({
    required this.display,
    required this.normalizedPoints,
    this.showAngleLabel = true,
  });

  final ImageDisplayRect display;
  final List<Offset> normalizedPoints;
  final bool showAngleLabel;

  @override
  void paint(Canvas canvas, Size size) {
    if (normalizedPoints.isEmpty) return;

    final screenPoints = normalizedPoints
        .map((p) => CoordinateHelper.normalizedToScreen(p, display))
        .toList();

    final linePaint = Paint()
      ..color = AppColors.lineYellow
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final pointPaint = Paint()
      ..color = AppColors.pointRed
      ..style = PaintingStyle.fill;

    if (screenPoints.length >= 2) {
      canvas.drawLine(screenPoints[0], screenPoints[1], linePaint);
    }
    if (screenPoints.length >= 3) {
      canvas.drawLine(screenPoints[1], screenPoints[2], linePaint);

      if (showAngleLabel) {
        final angle = AngleCalculator.calculateAngle(
          screenPoints[0],
          screenPoints[1],
          screenPoints[2],
        );
        _drawAngleLabel(canvas, screenPoints[1], angle);
      }
    }

    for (var i = 0; i < screenPoints.length; i++) {
      canvas.drawCircle(screenPoints[i], 10, pointPaint);
      _drawPointNumber(canvas, screenPoints[i], i + 1);
    }
  }

  void _drawAngleLabel(Canvas canvas, Offset center, double angle) {
    final text = '${angle.toStringAsFixed(1)}°';
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final padding = 8.0;
    final bgWidth = textPainter.width + padding * 2;
    final bgHeight = textPainter.height + padding;
    final bgRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - 28),
        width: bgWidth,
        height: bgHeight,
      ),
      const Radius.circular(6),
    );

    canvas.drawRRect(
      bgRect,
      Paint()..color = Colors.black.withValues(alpha: 0.65),
    );
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - 28 - textPainter.height / 2,
      ),
    );
  }

  void _drawPointNumber(Canvas canvas, Offset point, int number) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$number',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(
        point.dx - textPainter.width / 2,
        point.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant MeasurementCanvasPainter oldDelegate) {
    return oldDelegate.normalizedPoints != normalizedPoints ||
        oldDelegate.display.rect != display.rect;
  }
}
