import 'package:flutter/material.dart';

/// Font-independent disclosure indicator for all preview panels.
class FMPreviewChevron extends StatelessWidget {
  const FMPreviewChevron({super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(18, 18),
    painter: _ChevronPainter(Theme.of(context).colorScheme.onSurface),
  );
}

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .22, size.height * .38)
      ..lineTo(size.width * .5, size.height * .66)
      ..lineTo(size.width * .78, size.height * .38);
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = 1.6..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }
  @override
  bool shouldRepaint(covariant _ChevronPainter oldDelegate) => color != oldDelegate.color;
}
