import 'package:flutter/widgets.dart';
import 'engine.dart';
import 'runtime.dart';

/// Connects an externally owned component runtime to inherited engine selection.
/// Keep the runtime and child identity stable to preserve component state.
class FMEngineBinding extends StatefulWidget {
  const FMEngineBinding({
    super.key,
    required this.runtime,
    required this.registry,
    required this.appDefault,
    required this.onError,
    required this.child,
    this.engineId,
  });

  final FMComponentRuntime runtime;
  final FMEngineRegistry registry;
  final String appDefault;
  final String? engineId;
  final void Function(Object error, StackTrace stack) onError;
  final Widget child;

  @override
  State<FMEngineBinding> createState() => _FMEngineBindingState();
}

class _FMEngineBindingState extends State<FMEngineBinding> {
  int _generation = 0;
  FMEngine? _requested;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant FMEngineBinding oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.runtime, widget.runtime)) {
      oldWidget.runtime.cancelEngineSwitch();
      _requested = null;
    }
    _resolve();
  }

  void _resolve() {
    final id = FMEngineScope.resolve(context,
        explicit: widget.engineId, appDefault: widget.appDefault);
    final runtime = widget.runtime;
    FMEngine target;
    try {
      target = widget.registry.resolve(id, runtime.kind);
    } catch (error, stack) {
      _requested = null;
      runtime.cancelEngineSwitch();
      final generation = ++_generation;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && generation == _generation) widget.onError(error, stack);
      });
      return;
    }
    if (identical(target, _requested)) return;
    _requested = target;
    runtime.cancelEngineSwitch();
    final generation = ++_generation;
    if (identical(target, runtime.engine)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || generation != _generation) return;
      try {
        await runtime.switchEngine(target);
      } catch (error, stack) {
        if (mounted && generation == _generation) {
          _requested = null;
          widget.onError(error, stack);
        }
      }
    });
  }

  @override
  void dispose() {
    _generation++;
    widget.runtime.cancelEngineSwitch();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
