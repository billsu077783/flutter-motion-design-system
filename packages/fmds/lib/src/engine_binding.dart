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
    this.domainGraph,
    this.endpointId,
  // A domain binding consumes the committed domain selection, not local scope.

  }) : assert((domainGraph == null) == (endpointId == null));

  final FMComponentRuntime runtime;
  final FMEngineRegistry registry;
  final String appDefault;
  final String? engineId;
  final FMEngineDomainGraph? domainGraph;
  final String? endpointId;
  final void Function(Object error, StackTrace stack) onError;
  final Widget child;

  @override
  State<FMEngineBinding> createState() => _FMEngineBindingState();
}

class _FMEngineBindingState extends State<FMEngineBinding> {
  int _generation = 0;
  FMEngine? _requested;
  FMEngineDomainGraph? _attachedGraph;
  String? _attachedId;
  FMComponentRuntime? _attachedRuntime;

  void _detachEndpoint() {
    final runtime = _attachedRuntime;
    if (runtime != null) {
      _attachedGraph!.unmountEndpoint(_attachedId!, runtime);
    }
    _attachedGraph = null;
    _attachedId = null;
    _attachedRuntime = null;
  }

  void _resolveDomain() {
    final generation = ++_generation;
    final graph = widget.domainGraph!;
    final id = widget.endpointId!;
    final runtime = widget.runtime;
    try {
      final target = graph.engineOfEndpoint(id);
      if (widget.engineId != null && !identical(widget.registry.resolve(widget.engineId!, runtime.kind), target)) {
        throw StateError('Explicit component engine conflicts with committed domain');
      }
      if (!identical(_attachedRuntime, runtime)) {
        graph.mountEndpoint(id, runtime);
        _attachedGraph = graph;
        _attachedId = id;
        _attachedRuntime = runtime;
      }
    } catch (error, stack) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && generation == _generation) widget.onError(error, stack);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant FMEngineBinding oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.runtime, widget.runtime) ||
        !identical(oldWidget.domainGraph, widget.domainGraph) ||
        oldWidget.endpointId != widget.endpointId) {
      _detachEndpoint();
      oldWidget.runtime.cancelEngineSwitch();
      _requested = null;
    }
    _resolve();
  }

  void _resolve() {
    if (widget.domainGraph != null) {
      _resolveDomain();
      return;
    }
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
    _detachEndpoint();
    widget.runtime.cancelEngineSwitch();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
