part of 'runtime.dart';

/// Mounted strong relationships only. Ordinary layout and coordination do not
/// register here. All members must share the exact registered engine instance.
class FMEngineDomainGraph {
  final Map<String, Set<FMComponentRuntime>> _relations = {};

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
