import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';
import 'runtime_test.dart' show TestEngine, TestRenderer;

class NamedEngine extends TestEngine {
  NamedEngine(String id, super.renderer)
      : manifest = FMEngineManifest(id: id, version: '1',
            components: {FMComponentKind.button});
  @override
  final FMEngineManifest manifest;
}

void main() {
  testWidgets('domain binding mounts and follows committed domain without local override', (tester) async {
    final base = NamedEngine('base', TestRenderer());
    final target = NamedEngine('target', TestRenderer());
    final registry = FMEngineRegistry()..register(base)..register(target);
    final graph = FMEngineDomainGraph()
      ..declareEndpoint('a', FMComponentKind.button, base)
      ..declareEndpoint('b', FMComponentKind.button, base)
      ..registerEndpoints('ab', ['a', 'b']);
    final runtime = FMComponentRuntime(kind: FMComponentKind.button, engine: base);
    addTearDown(runtime.dispose);
    final errors = <Object>[];
    Widget tree(String? explicit) => FMEngineScope(engineId: 'target',
      child: FMEngineBinding(runtime: runtime, registry: registry,
        appDefault: 'base', domainGraph: graph, endpointId: 'a',
        engineId: explicit, onError: (error, stack) => errors.add(error),
        child: const SizedBox()));
    await tester.pumpWidget(tree(null));
    expect(runtime.engine, same(base));
    expect(graph.domainOf(runtime), contains(runtime));
    await expectLater(runtime.switchEngine(target), throwsStateError);
    final switching = graph.switchEndpointDomain('a', target);
    await tester.pump();
    await tester.pump();
    expect(await switching, isTrue);
    expect(runtime.engine, same(target));
    await tester.pumpWidget(tree('base'));
    expect(errors, hasLength(1));
    expect(runtime.engine, same(target));
    await tester.pumpWidget(const SizedBox());
    expect(graph.endpointDomain('a'), unorderedEquals(['a', 'b']));
    expect(graph.engineOfEndpoint('a'), same(target));
    graph.mountEndpoint('a', runtime);
  });

  testWidgets('binding follows scope and explicit selection without replacing runtime', (tester) async {
    final base = NamedEngine('base', TestRenderer());
    final local = NamedEngine('local', TestRenderer());
    final explicit = NamedEngine('explicit', TestRenderer());
    final registry = FMEngineRegistry()..register(base)..register(local)..register(explicit);
    final runtime = FMComponentRuntime(kind: FMComponentKind.button, engine: base);
    addTearDown(runtime.dispose);
    runtime.update(const FMComponentState(selected: true), const FMParameters());
    final errors = <Object>[];
    Widget tree(String scope, String? override) => FMEngineScope(
      engineId: scope,
      child: FMEngineBinding(runtime: runtime, registry: registry,
        appDefault: 'base', engineId: override,
        onError: (error, stack) => errors.add(error),
        child: const SizedBox()),
    );
    await tester.pumpWidget(tree('local', null));
    await tester.pump();
    await tester.pump();
    expect(runtime.engine, same(local));
    expect(local.renderer.state?.selected, isTrue);
    await tester.pumpWidget(tree('local', 'explicit'));
    await tester.pump();
    await tester.pump();
    expect(runtime.engine, same(explicit));
    expect(explicit.renderer.state?.selected, isTrue);
    await tester.pumpWidget(tree('local', 'missing'));
    await tester.pump();
    expect(errors, hasLength(1));
    expect(runtime.engine, same(explicit));
    await tester.pumpWidget(const SizedBox());
  });
}
