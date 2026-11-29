part of 'runtime.dart';

/// Mounted strong relationships only. Ordinary layout and coordination do not
/// register here. All members must share the exact registered engine instance.
class FMEngineDomainGraph {
  final Map<String, Set<FMComponentRuntime>> _relations = {};
  final Map<FMComponentRuntime, Object> _requests = Map.identity();
  int _revision = 0;

  /// Switch a mounted domain as one transaction. A topology change or a newer
  /// overlapping request invalidates pending work. No callbacks run during publication.
  Future<bool> switchDomain(FMComponentRuntime anchor, FMEngine target) async {
    anchor._checkAlive();
    if (!identical(anchor._domainGraph, this)) {
      throw StateError('Anchor is not registered in this graph');
    }
    final members = domainOf(anchor);
    final revision = _revision;
    final token = Object();
    for (final member in members) {
      if (!target.manifest.components.contains(member.kind)) {
        throw StateError('Unsupported domain component: ${member.kind}');
      }
    }
    for (final member in members) {
      _requests[member] = token;
    }
    bool valid() => revision == _revision && members.every((member) =>
        !member._disposed && identical(_requests[member], token));
    final prepared = <FMComponentRuntime, FMComponentRenderer>{};
    try {
      if (members.every((member) => identical(member.engine, target))) return true;
      await target.initialize();
      if (!valid()) return false;
      await SchedulerBinding.instance.endOfFrame;
      if (!valid()) return false;
      for (final member in members) {
        if (!valid()) return false;
        prepared[member] = member._prepare(target);
      }
      if (!valid()) return false;
      // Refresh state after all configuration callbacks have completed.
      for (final member in members) {
        prepared[member]!.update(member._state, member._parameters);
      }
      if (!valid()) return false;
      final previous = <FMComponentRuntime, FMComponentRenderer>{};
      for (final member in members) {
        previous[member] = member._renderer;
        member._renderer = prepared[member]!;
        member._engine = target;
      }
      prepared.clear(); // Ownership transferred; rollback must not release these.
      for (final member in members) {
        if (!member._disposed) {
          _reporting(() => member._syncTicker());
          _reporting(() => member.notifyListeners());
        }
      }
      for (final renderer in previous.values) {
        _release(renderer);
      }
      return true;
    } finally {
      for (final renderer in prepared.values) {
        _release(renderer);
      }
      for (final member in members) {
        if (identical(_requests[member], token)) _requests.remove(member);
      }
    }
  }

  void _reporting(VoidCallback action) {
    try {
      action();
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack,
          library: 'FMDS engine domain'));
    }
  }

  void _release(FMComponentRenderer renderer) {
    _reporting(renderer.detach);
    _reporting(renderer.dispose);
  }


  void register(String id, Iterable<FMComponentRuntime> participants) {
    if (id.isEmpty || _relations.containsKey(id)) {
      throw StateError('Invalid or duplicate relation: $id');
    }
    final members = Set<FMComponentRuntime>.identity()..addAll(participants);
    if (members.length < 2) throw ArgumentError('At least two distinct members required');
    final engine = members.first.engine;
    for (final member in members) {
      member._checkAlive();
      if (!identical(member.engine, engine)) {
        throw StateError('Strong relation requires the same engine instance');
      }
      if (member._domainGraph != null && !identical(member._domainGraph, this)) {
        throw StateError('Runtime already belongs to another relationship graph');
      }
    }
    _revision++;
    _relations[id] = members;
    for (final member in members) {
      member.cancelEngineSwitch();
      member._domainGraph = this;
    }
  }

  Set<FMComponentRuntime> domainOf(FMComponentRuntime member) {
    final result = Set<FMComponentRuntime>.identity()..add(member);
    var changed = true;
    while (changed) {
      changed = false;
      for (final edge in _relations.values) {
        if (edge.any(result.contains)) {
          final size = result.length;
          result.addAll(edge);
          changed = changed || size != result.length;
        }
      }
    }
    return Set.unmodifiable(result);
  }

  void unregister(String id) {
    final removed = _relations.remove(id);
    if (removed == null) return;
    _revision++;
    for (final member in removed) {
      if (!_relations.values.any((edge) => edge.contains(member))) {
        member._domainGraph = null;
      }
    }
  }

  void _removeRuntime(FMComponentRuntime member) {
    final ids = _relations.entries.where((entry) => entry.value.contains(member))
        .map((entry) => entry.key).toList();
    for (final id in ids) {
      unregister(id);
    }
  }
}
