import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';
import 'runtime_test.dart' show TestEngine, TestRenderer;

class MultiEngine extends TestEngine {
  MultiEngine() : super(TestRenderer());
  @override
  FMComponentRenderer createRenderer(FMComponentKind kind) => TestRenderer();
}

void main() {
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
