import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import '../config/config.dart';

// Pintor para la línea de puntos vertical
class DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.primaryLime.withOpacity(0.5) // Color de la línea (lima suave)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    const double dashHeight = 5;
    const double dashSpace = 5;
    double startY = 0;

    while (startY < size.height) {
      canvas.drawLine(Offset(0, startY), Offset(0, startY + dashHeight), paint);
      startY += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
