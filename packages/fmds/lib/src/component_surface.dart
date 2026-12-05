import 'package:flutter/widgets.dart';
import 'runtime.dart';
import 'engine.dart';

/// Paints the runtime below foreground content without rebuilding on each tick.
/// The host owns the runtime and its lifetime.
class FMComponentSurface extends StatelessWidget {
  const FMComponentSurface({super.key, required this.runtime, required this.child, this.configureLayout});
  final FMComponentRuntime runtime;
  final Widget child;
  /// Paint-local configuration; must not notify listeners or change layout.
  final void Function(FMComponentRenderer, Size)? configureLayout;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RuntimePainter(runtime, configureLayout),
    child: child,
  );
}

class _RuntimePainter extends CustomPainter {
  _RuntimePainter(this.runtime, this.configureLayout) : super(repaint: runtime);
  final FMComponentRuntime runtime;

  final void Function(FMComponentRenderer, Size)? configureLayout;

  @override
  void paint(Canvas canvas, Size size) => runtime.paint(canvas, size, configureLayout: configureLayout);

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(covariant _RuntimePainter oldDelegate) =>
      oldDelegate.runtime != runtime || oldDelegate.configureLayout != configureLayout;
}
