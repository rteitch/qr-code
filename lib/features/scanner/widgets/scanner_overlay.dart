import 'package:flutter/material.dart';
import '../../../core/utils/constants.dart';

class ScannerOverlay extends StatelessWidget {
  const ScannerOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      painter: _ViewfinderPainter(),
      child: SizedBox.expand(),
    );
  }
}

class _ViewfinderPainter extends CustomPainter {
  const _ViewfinderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cutoutSide = (size.shortestSide * 0.68).clamp(180.0, 290.0);
    final cutoutRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: cutoutSide,
      height: cutoutSide,
    );
    const radius = Radius.circular(20);
    final cutoutRRect = RRect.fromRectAndRadius(cutoutRect, radius);

    // Translucent dark scrim outside the viewfinder box
    final scrimPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(cutoutRRect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      scrimPath,
      Paint()..color = const Color(0x80000000),
    );

    // High-contrast corner brackets
    final bracketPaint = Paint()
      ..color = AppConstants.accentCyan
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    const cornerLen = 28.0;
    const r = 18.0;
    final left = cutoutRect.left;
    final right = cutoutRect.right;
    final top = cutoutRect.top;
    final bottom = cutoutRect.bottom;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + cornerLen)
        ..lineTo(left, top + r)
        ..quadraticBezierTo(left, top, left + r, top)
        ..lineTo(left + cornerLen, top),
      bracketPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(right - cornerLen, top)
        ..lineTo(right - r, top)
        ..quadraticBezierTo(right, top, right, top + r)
        ..lineTo(right, top + cornerLen),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(right, bottom - cornerLen)
        ..lineTo(right, bottom - r)
        ..quadraticBezierTo(right, bottom, right - r, bottom)
        ..lineTo(right - cornerLen, bottom),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(left + cornerLen, bottom)
        ..lineTo(left + r, bottom)
        ..quadraticBezierTo(left, bottom, left, bottom - r)
        ..lineTo(left, bottom - cornerLen),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
