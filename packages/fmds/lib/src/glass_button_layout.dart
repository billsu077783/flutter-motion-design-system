import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'engine.dart';
import 'fm_button.dart';
import 'glass_engine.dart';
import 'runtime.dart';

/// Centered glass button in a bounded scene viewport. Dimensions are logical
/// pixels; oversized requests are fitted to the available viewport.
class FMGlassButtonLayout extends StatelessWidget {
  const FMGlassButtonLayout({super.key, required this.runtime,
    required this.componentSize, required this.cornerRadius,
    required this.child, required this.onPressed,
    this.parameters = const FMParameters()});
  final FMComponentRuntime runtime;
  final Size componentSize;
  final double cornerRadius;
  final Widget child;
  final VoidCallback? onPressed;
  final FMParameters parameters;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final viewport = constraints.biggest;
    if (!viewport.isFinite || viewport.isEmpty) {
      return const SizedBox.shrink();
    }
    final fitted = Size(math.min(componentSize.width, viewport.width),
      math.min(componentSize.height, viewport.height));
    final geometry = FMGlassGeometry.fromLayout(viewport, fitted, cornerRadius);
    return SizedBox.fromSize(size: viewport, child: FMButton(
      runtime: runtime, parameters: parameters, onPressed: onPressed,
      interactionInsets: geometry.interactionInsets(viewport),
      interactionRadius: geometry.layoutRadius(viewport),
      configureLayout: (renderer, size) {
        if (renderer is FMGlassRenderer) renderer.geometry = geometry;
      },
      child: child));
  });
}
