import 'package:flutter/widgets.dart';
import 'engine.dart';
import 'runtime.dart';

/// One declarative selection owner per connected domain. Endpoints and their
/// relationships must be declared before this widget is mounted.
class FMEngineDomainScope extends StatefulWidget {
  FMEngineDomainScope({
    super.key,
    required this.graph,
    required this.anchor,
    required this.registry,
    required this.appDefault,
    required this.onError,
    required this.child,
    this.engineId,
    Map<String, String> memberExplicit = const {},
    Map<String, String> memberInherited = const {},
  }) : memberExplicit = Map.unmodifiable(memberExplicit),
       memberInherited = Map.unmodifiable(memberInherited);

  final FMEngineDomainGraph graph;
  final String anchor;
  final FMEngineRegistry registry;
  final String appDefault;
  final String? engineId;
  final Map<String, String> memberExplicit, memberInherited;
  final void Function(Object, StackTrace) onError;
  final Widget child;

  @override
  State<FMEngineDomainScope> createState() => _FMEngineDomainScopeState();
}

class _FMEngineDomainScopeState extends State<FMEngineDomainScope> {
  int _generation = 0;
  FMEngineDomainGraph? _claimedGraph;
  String? _claimedAnchor;

  void _release() {
    _claimedGraph?.releaseSelection(_claimedAnchor!, this);
    _claimedGraph = null;
    _claimedAnchor = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant FMEngineDomainScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.graph, widget.graph) || oldWidget.anchor != widget.anchor) {
      _release();
    }
    _schedule();
  }

  void _schedule() {
    final generation = ++_generation;
    _claimedGraph?.cancelEndpointSwitch(_claimedAnchor!);
    final scope = context.dependOnInheritedWidgetOfExactType<FMEngineScope>()?.engineId;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || generation != _generation) return;
      try {
        widget.graph.claimSelection(widget.anchor, this);
        _claimedGraph = widget.graph;
        _claimedAnchor = widget.anchor;
        final target = widget.graph.resolveEndpointEngine(widget.anchor,
          widget.registry, domainExplicit: widget.engineId,
          memberExplicit: widget.memberExplicit, domainScope: scope,
          memberInherited: widget.memberInherited, appDefault: widget.appDefault);
        await widget.graph.switchEndpointDomain(widget.anchor, target);
      } catch (error, stack) {
        if (mounted && generation == _generation) widget.onError(error, stack);
      }
    });
  }

  @override
  void dispose() {
    _generation++;
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
