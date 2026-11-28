import 'package:flutter/widgets.dart';
import 'runtime.dart';

/// Paints the runtime below foreground content without rebuilding on each tick.
/// The host owns the runtime and its lifetime.
class FMComponentSurface extends StatelessWidget {
  const FMComponentSurface({super.key, required this.runtime, required this.child});
  final FMComponentRuntime runtime;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RuntimePainter(runtime),
    child: child,
  );
}

class _RuntimePainter extends CustomPainter {
  _RuntimePainter(this.runtime) : super(repaint: runtime);
  final FMComponentRuntime runtime;

  @override
  void paint(Canvas canvas, Size size) => runtime.paint(canvas, size);

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(covariant _RuntimePainter oldDelegate) =>
      oldDelegate.runtime != runtime;
}
