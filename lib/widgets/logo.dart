import 'package:flutter/material.dart';

import '../theme.dart';

/// The "radar target" mark from the web app's `app/icon.svg`, redrawn as a
/// widget so it scales crisply anywhere in the UI (nav bar, splash, empty
/// states) without shipping a raster asset.
class RadarLogo extends StatelessWidget {
  final double size;
  const RadarLogo({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _RadarLogoPainter()),
    );
  }
}

class _RadarLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 32;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(6 * s));
    canvas.drawRRect(rrect, Paint()..color = AppColors.corp);

    final center = Offset(16 * s, 16 * s);
    final ringPaint = Paint()
      ..color = AppColors.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * s;
    canvas.drawCircle(center, 9 * s, ringPaint);
    canvas.drawCircle(center, 4 * s, ringPaint);

    final needlePaint = Paint()
      ..color = AppColors.highlight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, Offset(16 * s, 6 * s), needlePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
