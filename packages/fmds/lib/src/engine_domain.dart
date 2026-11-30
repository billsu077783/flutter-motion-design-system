part of 'runtime.dart';

/// Strong relationships with optional stable, unmounted endpoints. Ordinary layout and coordination do not
/// register here. All members must share the exact registered engine instance.
class FMEngineDomainGraph {
  final Map<String, Set<FMComponentRuntime>> _relations = {};
  final Map<FMComponentRuntime, Object> _requests = Map.identity();
  final Map<String, Object> _endpointRequests = {};
  final Map<String, Object> _owners = {};

  void claimSelection(String anchor, Object owner) {
    final ids = endpointDomain(anchor);
    if (ids.any((id) => _owners[id] != null && !identical(_owners[id], owner))) {
      throw StateError('Domain already has a selection owner');
    }
    _owners[anchor] = owner;
  }

  void releaseSelection(String anchor, Object owner) {
    if (!identical(_owners[anchor], owner)) return;
    cancelEndpointSwitch(anchor);
    _owners.remove(anchor);
  }

  final Map<String, FMComponentKind> _kinds = {};
  final Map<String, FMEngine> _engines = {};
  final Map<String, FMComponentRuntime> _mounted = {};
  final Map<String, Set<String>> _stableRelations = {};

  void declareEndpoint(String id, FMComponentKind kind, FMEngine engine) {
    if (id.isEmpty || _kinds.containsKey(id)) throw StateError('Invalid endpoint: $id');
    if (!engine.manifest.components.contains(kind)) throw StateError('Unsupported endpoint kind');
    _kinds[id] = kind;
    _engines[id] = engine;

  }

  FMEngine engineOfEndpoint(String id) =>
      _engines[id] ?? (throw StateError('Unknown endpoint: $id'));

  Set<String> endpointDomain(String id) {
    engineOfEndpoint(id);
    final result = <String>{id};
    var changed = true;
    while (changed) {
      changed = false;
      for (final edge in _stableRelations.values) {
        if (edge.any(result.contains)) {
          final size = result.length;
          result.addAll(edge);
          changed = changed || size != result.length;
        }
      }
    }
    return Set.unmodifiable(result);
  }

  void registerEndpoints(String relationId, Iterable<String> endpoints) {
    final ids = endpoints.toSet();
    if (relationId.isEmpty || _stableRelations.containsKey(relationId) ||
        _relations.containsKey(relationId) || ids.length < 2) {
      throw StateError('Invalid stable relation');
    }
    final engine = engineOfEndpoint(ids.first);
    for (final id in ids) {
      if (!identical(engineOfEndpoint(id), engine)) throw StateError('Conflicting endpoint engines');
    }
    final owners = Set<Object>.identity();
    for (final id in ids) {
      for (final member in endpointDomain(id)) {
        final owner = _owners[member];
        if (owner != null) owners.add(owner);
      }
    }
    if (owners.length > 1) throw StateError('Cannot merge domains with distinct selection owners');
    for (final id in ids) {
      cancelEndpointSwitch(id);
    }
    _stableRelations[relationId] = ids;

  }

  void mountEndpoint(String id, FMComponentRuntime runtime) {
    runtime._checkAlive();
    if (_mounted.containsKey(id) || runtime._domainGraph != null ||
        _kinds[id] != runtime.kind || !identical(engineOfEndpoint(id), runtime.engine)) {
      throw StateError('Incompatible endpoint mount: $id');
    }
    runtime.cancelEngineSwitch();
    cancelEndpointSwitch(id);
    _mounted[id] = runtime;
    runtime._domainGraph = this;

  }

  void unmountEndpoint(String id, FMComponentRuntime runtime) {
    if (!identical(_mounted[id], runtime)) return;
    cancelEndpointSwitch(id);
    _mounted.remove(id);
    runtime._domainGraph = null;

  }

  void removeEndpoint(String id) {
    if (_owners.containsKey(id) || _mounted.containsKey(id) || _stableRelations.values.any((edge) => edge.contains(id))) {
      throw StateError('Endpoint still in use: $id');
    }
    cancelEndpointSwitch(id);
    _kinds.remove(id);
    _engines.remove(id);

  }

  String? _endpointOf(FMComponentRuntime runtime) {
    for (final entry in _mounted.entries) {
      if (identical(entry.value, runtime)) return entry.key;
    }
    return null;
  }


  /// Switch a mounted domain as one transaction. A topology change or a newer
  /// overlapping request invalidates pending work. No callbacks run during publication.
  Future<bool> switchDomain(FMComponentRuntime anchor, FMEngine target) async {
    anchor._checkAlive();
    if (!identical(anchor._domainGraph, this)) {
      throw StateError('Anchor is not registered in this graph');
    }
    final endpoint = _endpointOf(anchor);
    final endpointIds = endpoint == null ? <String>{} : endpointDomain(endpoint);
    return _switch(domainOf(anchor), endpointIds, target);
  }

  /// Resolves the entire declared domain, including unmounted endpoints.
  FMEngine resolveEndpointEngine(String anchor, FMEngineRegistry registry, {
    String? domainExplicit, Map<String, String> memberExplicit = const {},
    String? domainScope, Map<String, String> memberInherited = const {},
    required String appDefault,
  }) {
    final ids = endpointDomain(anchor);
    final explicit = ids.map((id) => memberExplicit[id]).whereType<String>().toSet();
    if (explicit.length > 1 || (domainExplicit != null && explicit.any((id) => id != domainExplicit))) {
      throw StateError('Conflicting explicit domain engines');
    }
    String? selected = domainExplicit ?? (explicit.isEmpty ? null : explicit.single) ?? domainScope;
    if (selected == null) {
      final inherited = ids.map((id) => memberInherited[id] ?? appDefault).toSet();
      if (inherited.length != 1) throw StateError('Ambiguous inherited domain engines');
      selected = inherited.single;
    }
    final engine = registry.resolve(selected, _kinds[anchor]!);
    for (final id in ids) {
      registry.resolve(selected, _kinds[id]!);
    }
    return engine;
  }

  /// Invalidate pending endpoint transactions without changing committed engines.
  void cancelEndpointSwitch(String anchor) {
    if (!_engines.containsKey(anchor)) return;
    for (final id in endpointDomain(anchor)) {
      _endpointRequests.remove(id);
    }
  }

  Future<bool> switchEndpointDomain(String anchor, FMEngine target) {
    final ids = endpointDomain(anchor);
    return _switch(ids.map((id) => _mounted[id]).whereType<FMComponentRuntime>().toSet(), ids, target);
  }

  Future<bool> _switch(Set<FMComponentRuntime> members, Set<String> endpointIds, FMEngine target) async {
    for (final id in endpointIds) {
      if (!target.manifest.components.contains(_kinds[id])) throw StateError('Unsupported endpoint: $id');
    }
    final token = Object();
    for (final member in members) {
      if (!target.manifest.components.contains(member.kind)) {
        throw StateError('Unsupported domain component: ${member.kind}');
      }
    }
    for (final member in members) {
      _requests[member] = token;
    }
    for (final id in endpointIds) {
      _endpointRequests[id] = token;
    }
    bool valid() => endpointIds.every((id) => identical(_endpointRequests[id], token)) && members.every((member) =>
        !member._disposed && identical(_requests[member], token));
    final prepared = <FMComponentRuntime, FMComponentRenderer>{};
    try {
      if (members.every((member) => identical(member.engine, target)) &&
          endpointIds.every((id) => identical(_engines[id], target))) return true;
      await FMEngineInitialization.ensure(target);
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
      for (final id in endpointIds) {
        _engines[id] = target;
      }
      prepared.clear(); // Ownership transferred; rollback must not release these.
      for (final member in members) {
        if (!member._disposed) {
          _reporting(() => member._syncTicker());
          _reporting(member._notifyDomainCommit);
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
      for (final id in endpointIds) {
        if (identical(_endpointRequests[id], token)) _endpointRequests.remove(id);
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
    if (id.isEmpty || _relations.containsKey(id) || _stableRelations.containsKey(id)) {
      throw StateError('Invalid or duplicate relation: $id');
    }
    final members = Set<FMComponentRuntime>.identity()..addAll(participants);
    if (members.length < 2) throw ArgumentError('At least two distinct members required');
    final engine = members.first.engine;
    for (final member in members) {
      member._checkAlive();
      if (_endpointOf(member) != null) throw StateError('Use stable endpoint relations');
      if (!identical(member.engine, engine)) {
        throw StateError('Strong relation requires the same engine instance');
      }
      if (member._domainGraph != null && !identical(member._domainGraph, this)) {
        throw StateError('Runtime already belongs to another relationship graph');
      }
    }

    for (final member in members) {
      for (final affected in domainOf(member)) {
        _requests.remove(affected);
      }
    }
    _relations[id] = members;
    for (final member in members) {
      member.cancelEngineSwitch();
      member._domainGraph = this;
    }
  }

  Set<FMComponentRuntime> domainOf(FMComponentRuntime member) {
    final endpoint = _endpointOf(member);
    if (endpoint != null) {
      return Set.unmodifiable(endpointDomain(endpoint).map((id) => _mounted[id]).whereType<FMComponentRuntime>());
    }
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
    final stable = _stableRelations[id];
    if (stable != null) {
      cancelEndpointSwitch(stable.first);
      _stableRelations.remove(id);

      return;
    }
    final removed = _relations[id];
    if (removed == null) return;
    for (final member in domainOf(removed.first)) {
      _requests.remove(member);
    }
    _relations.remove(id);

    for (final member in removed) {
      if (!_relations.values.any((edge) => edge.contains(member))) {
        member._domainGraph = null;
      }
    }
  }

  void _removeRuntime(FMComponentRuntime member) {
    final endpoint = _endpointOf(member);
    if (endpoint != null) unmountEndpoint(endpoint, member);
    final ids = _relations.entries.where((entry) => entry.value.contains(member))
        .map((entry) => entry.key).toList();
    for (final id in ids) {
      unregister(id);
    }
  }
}
