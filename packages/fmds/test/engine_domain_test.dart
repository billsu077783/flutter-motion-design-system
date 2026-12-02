import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';
import 'runtime_test.dart' show TestEngine, TestRenderer;

class MultiEngine extends TestEngine {
  MultiEngine() : super(TestRenderer());
  @override
  FMComponentRenderer createRenderer(FMComponentKind kind) => TestRenderer();
}

class RecordingEngine extends MultiEngine {
  RecordingEngine({this.failAt});
  final int? failAt;
  final created = <TestRenderer>[];
  @override
  FMComponentRenderer createRenderer(FMComponentKind kind) {
    final renderer = TestRenderer(fail: created.length == failAt);
    created.add(renderer);
    return renderer;
  }
}

class NamedDomainEngine implements FMEngine {
  NamedDomainEngine(this.id);
  final String id;
  @override
  FMEngineManifest get manifest => FMEngineManifest(id: id, version: '1',
      components: {FMComponentKind.button});
  @override
  Future<void> initialize() async {}
  @override
  FMComponentRenderer createRenderer(FMComponentKind kind) => TestRenderer();
  @override
  void dispose() {}
}

class DeferredDomainEngine extends MultiEngine {
  final ready = Completer<void>();
  @override
  Future<void> initialize() => ready.future;
}

void main() {
  testWidgets('stable endpoint disposal invalidates pending domain switch', (tester) async {
    final old = MultiEngine(), target = DeferredDomainEngine();
    final graph = FMEngineDomainGraph()
      ..declareEndpoint('a', FMComponentKind.button, old)
      ..declareEndpoint('b', FMComponentKind.button, old)
      ..registerEndpoints('ab', ['a', 'b']);
    final a = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    final b = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    graph.mountEndpoint('a', a);
    graph.mountEndpoint('b', b);
    final pending = graph.switchEndpointDomain('a', target);
    b.dispose();
    target.ready.complete();
    await tester.pump();
    expect(await pending, isFalse);
    expect(a.engine, same(old));
    expect(graph.engineOfEndpoint('b'), same(old));
    final replacement = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    addTearDown(replacement.dispose);
    graph.mountEndpoint('b', replacement);
    expect(graph.domainOf(a), unorderedEquals([a, replacement]));
  });

  test('stable hyperedges support cycles and preserve engines after split', () {
    final engine = MultiEngine();
    final graph = FMEngineDomainGraph();
    for (final id in ['a', 'b', 'c', 'd']) {
      graph.declareEndpoint(id, FMComponentKind.button, engine);
    }
    graph.registerEndpoints('abc', ['a', 'b', 'c']);
    graph.registerEndpoints('ca', ['c', 'a']);
    graph.registerEndpoints('cd', ['c', 'd']);
    expect(graph.endpointDomain('a'), unorderedEquals(['a', 'b', 'c', 'd']));
    graph.unregister('cd');
    expect(graph.endpointDomain('a'), unorderedEquals(['a', 'b', 'c']));
    expect(graph.endpointDomain('d'), unorderedEquals(['d']));
    expect(graph.engineOfEndpoint('d'), same(engine));
  });

  test('selection ownership rejects duplicate claims and conflicting merges', () {
    final engine = MultiEngine();
    final graph = FMEngineDomainGraph()
      ..declareEndpoint('a', FMComponentKind.button, engine)
      ..declareEndpoint('b', FMComponentKind.button, engine)
      ..declareEndpoint('c', FMComponentKind.button, engine)
      ..registerEndpoints('ab', ['a', 'b']);
    final first = Object(), second = Object();
    graph.claimSelection('a', first);
    expect(() => graph.claimSelection('b', second), throwsStateError);
    graph.claimSelection('c', second);
    expect(() => graph.registerEndpoints('bc', ['b', 'c']), throwsStateError);
    graph.releaseSelection('a', second);
    expect(() => graph.claimSelection('b', second), throwsStateError);
    graph.releaseSelection('a', first);
    graph.registerEndpoints('bc', ['b', 'c']);
    expect(graph.endpointDomain('a'), unorderedEquals(['a', 'b', 'c']));
  });

  test('concurrent initialization shares one future and permits retry', () async {
    final engine = DeferredDomainEngine();
    final first = FMEngineInitialization.ensure(engine);
    final second = FMEngineInitialization.ensure(engine);
    expect(identical(first, second), isTrue);
    final assertion = expectLater(first, throwsStateError);
    engine.ready.completeError(StateError('failed'));
    await assertion;
    final retry = FMEngineInitialization.ensure(engine);
    expect(identical(first, retry), isFalse);
    await expectLater(retry, throwsStateError);
  });

  testWidgets('unrelated topology does not cancel pending domain switch', (tester) async {
    final old = MultiEngine(), target = DeferredDomainEngine();
    final graph = FMEngineDomainGraph()
      ..declareEndpoint('a', FMComponentKind.button, old)
      ..declareEndpoint('b', FMComponentKind.button, old)
      ..declareEndpoint('c', FMComponentKind.button, old)
      ..declareEndpoint('d', FMComponentKind.button, old)
      ..registerEndpoints('ab', ['a', 'b']);
    final switching = graph.switchEndpointDomain('a', target);
    graph.registerEndpoints('cd', ['c', 'd']);
    graph.unregister('cd');
    target.ready.complete();
    await tester.pump();
    await tester.pump();
    expect(await switching, isTrue);
    expect(graph.engineOfEndpoint('b'), same(target));
    expect(graph.engineOfEndpoint('c'), same(old));
  });

  testWidgets('affected topology invalidates switch even after edge restoration', (tester) async {
    final old = MultiEngine(), target = DeferredDomainEngine();
    final graph = FMEngineDomainGraph()
      ..declareEndpoint('a', FMComponentKind.button, old)
      ..declareEndpoint('b', FMComponentKind.button, old)
      ..registerEndpoints('ab', ['a', 'b']);
    final switching = graph.switchEndpointDomain('a', target);
    graph.unregister('ab');
    graph.registerEndpoints('ab', ['a', 'b']);
    target.ready.complete();
    await tester.pump();
    expect(await switching, isFalse);
    expect(graph.engineOfEndpoint('a'), same(old));
    expect(graph.engineOfEndpoint('b'), same(old));
  });

  testWidgets('latest overlapping domain request wins', (tester) async {
    final old = MultiEngine(), slow = DeferredDomainEngine(), fast = MultiEngine();
    final graph = FMEngineDomainGraph()
      ..declareEndpoint('a', FMComponentKind.button, old)
      ..declareEndpoint('b', FMComponentKind.button, old)
      ..registerEndpoints('ab', ['a', 'b']);
    final older = graph.switchEndpointDomain('a', slow);
    final newer = graph.switchEndpointDomain('b', fast);
    await tester.pump();
    await tester.pump();
    expect(await newer, isTrue);
    slow.ready.complete();
    await tester.pump();
    expect(await older, isFalse);
    expect(graph.engineOfEndpoint('a'), same(fast));
    expect(graph.engineOfEndpoint('b'), same(fast));
  });

  testWidgets('resolve and switch a fully unmounted domain', (tester) async {
    final old = NamedDomainEngine('old'), target = NamedDomainEngine('target');
    final registry = FMEngineRegistry()..register(old)..register(target);
    final graph = FMEngineDomainGraph()
      ..declareEndpoint('a', FMComponentKind.button, old)
      ..declareEndpoint('b', FMComponentKind.button, old)
      ..registerEndpoints('ab', ['a', 'b']);
    expect(graph.resolveEndpointEngine('a', registry, appDefault: 'old',
        memberExplicit: {'b': 'target'}), same(target));
    expect(graph.resolveEndpointEngine('a', registry, appDefault: 'old',
        domainScope: 'target'), same(target));
    expect(() => graph.resolveEndpointEngine('a', registry, appDefault: 'old',
        memberInherited: {'b': 'target'}), throwsStateError);
    expect(() => graph.resolveEndpointEngine('a', registry, appDefault: 'old',
        domainExplicit: 'old', memberExplicit: {'b': 'target'}), throwsStateError);
    final switching = graph.switchEndpointDomain('a', target);
    await tester.pump();
    await tester.pump();
    expect(await switching, isTrue);
    expect(graph.engineOfEndpoint('a'), same(target));
    expect(graph.engineOfEndpoint('b'), same(target));
  });

  testWidgets('stable unmounted endpoint retains domain target and rejects stale mount', (tester) async {
    final old = MultiEngine(), target = MultiEngine();
    final graph = FMEngineDomainGraph()
      ..declareEndpoint('a', FMComponentKind.button, old)
      ..declareEndpoint('b', FMComponentKind.button, old)
      ..registerEndpoints('ab', ['a', 'b']);
    final a = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    addTearDown(a.dispose);
    graph.mountEndpoint('a', a);
    final switching = graph.switchDomain(a, target);
    await tester.pump();
    await tester.pump();
    expect(await switching, isTrue);
    expect(graph.engineOfEndpoint('b'), same(target));
    final stale = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    addTearDown(stale.dispose);
    expect(() => graph.mountEndpoint('b', stale), throwsStateError);
    final b = FMComponentRuntime(kind: FMComponentKind.button, engine: target);
    addTearDown(b.dispose);
    graph.mountEndpoint('b', b);
    expect(graph.domainOf(a), unorderedEquals([a, b]));
    b.dispose();
    expect(graph.endpointDomain('a'), unorderedEquals(['a', 'b']));
    expect(graph.domainOf(a), unorderedEquals([a]));
  });

  testWidgets('domain switch publishes all members before notification', (tester) async {
    final old = RecordingEngine(), target = RecordingEngine();
    final a = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    final b = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    final graph = FMEngineDomainGraph()..register('ab', [a, b]);
    final observedEngines = <FMEngine>[];
    a.addListener(() {
      observedEngines.add(b.engine);
    });
    final switching = graph.switchDomain(a, target);
    b.update(const FMComponentState(selected: true), const FMParameters());
    await tester.pump();
    await tester.pump();
    expect(await switching, isTrue);
    expect(a.engine, same(target));
    expect(b.engine, same(target));
    expect(target.created.where((r) => r.state?.selected == true).length, 1);
    expect(old.created.every((r) => r.disposals == 1), isTrue);
    expect(observedEngines, hasLength(1));
    expect(observedEngines.single, same(target));
  });

  testWidgets('failed member preparation rolls back whole domain', (tester) async {
    final old = RecordingEngine(), target = RecordingEngine(failAt: 1);
    final a = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    final b = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    final graph = FMEngineDomainGraph()..register('ab', [a, b]);
    final assertion = expectLater(graph.switchDomain(a, target), throwsStateError);
    await tester.pump();
    await tester.pump();
    await assertion;
    expect(a.engine, same(old));
    expect(b.engine, same(old));
    expect(old.created.every((r) => r.disposals == 0), isTrue);
    expect(target.created.every((r) => r.disposals == 1), isTrue);
  });

  test('strong relations are transitive and split after removal', () {
    final engine = MultiEngine();
    FMComponentRuntime make() {
      final runtime = FMComponentRuntime(kind: FMComponentKind.button, engine: engine);
      addTearDown(runtime.dispose);
      return runtime;
    }
    final a = make(), b = make(), c = make();
    final graph = FMEngineDomainGraph();
    graph.register('ab', [a, b]);
    graph.register('bc', [b, c]);
    expect(graph.domainOf(a), unorderedEquals([a, b, c]));
    expect(() => a.replaceEngine(MultiEngine()), throwsStateError);
    graph.unregister('bc');
    expect(graph.domainOf(a), unorderedEquals([a, b]));
    c.replaceEngine(MultiEngine());
    expect(c.engine, isNot(same(engine)));
  });

  test('conflicting registration is rejected without locking members', () {
    final a = FMComponentRuntime(kind: FMComponentKind.button, engine: MultiEngine());
    final b = FMComponentRuntime(kind: FMComponentKind.button, engine: MultiEngine());
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    final graph = FMEngineDomainGraph();
    expect(() => graph.register('ab', [a, b]), throwsStateError);
    expect(graph.domainOf(a), unorderedEquals([a]));
    a.replaceEngine(MultiEngine());
  });

  test('async direct switch is rejected and disposal releases mounted relation', () async {
    final engine = MultiEngine();
    final a = FMComponentRuntime(kind: FMComponentKind.button, engine: engine);
    final b = FMComponentRuntime(kind: FMComponentKind.button, engine: engine);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    final graph = FMEngineDomainGraph();
    graph.register('ab', [a, b]);
    await expectLater(a.switchEngine(MultiEngine()), throwsStateError);
    a.dispose();
    b.replaceEngine(MultiEngine());
  });
}
