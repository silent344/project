import 'package:flutter/material.dart';

/// Paints two layered smooth waves anchored at the bottom-right of a card.
class DualWavePainter extends CustomPainter {
  final Color backWaveColor;
  final Color frontWaveColor;

  const DualWavePainter({
    required this.backWaveColor,
    required this.frontWaveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final backPaint = Paint()..color = backWaveColor;
    final frontPaint = Paint()..color = frontWaveColor;

    final path1 = Path()
      ..moveTo(size.width * 0.54, size.height)
      ..cubicTo(
        size.width * 0.72,
        size.height * 0.86,
        size.width * 0.75,
        size.height * 0.14,
        size.width,
        size.height * 0.04,
      )
      ..lineTo(size.width, size.height)
      ..close();

    final path2 = Path()
      ..moveTo(size.width * 0.68, size.height)
      ..cubicTo(
        size.width * 0.84,
        size.height * 0.84,
        size.width * 0.86,
        size.height * 0.40,
        size.width,
        size.height * 0.30,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path1, backPaint);
    canvas.drawPath(path2, frontPaint);
  }

  @override
  bool shouldRepaint(covariant DualWavePainter oldDelegate) {
    return oldDelegate.backWaveColor != backWaveColor ||
        oldDelegate.frontWaveColor != frontWaveColor;
  }
}
