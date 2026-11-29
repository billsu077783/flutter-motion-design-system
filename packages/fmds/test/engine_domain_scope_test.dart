import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';
import 'engine_binding_test.dart' show NamedEngine;
import 'runtime_test.dart' show TestRenderer;

void main() {
  testWidgets('domain scope resolves inherited selection and rejects conflicting update', (tester) async {
    final base = NamedEngine('base', TestRenderer());
    final target = NamedEngine('target', TestRenderer());
    final registry = FMEngineRegistry()..register(base)..register(target);
    final graph = FMEngineDomainGraph()
      ..declareEndpoint('a', FMComponentKind.button, base)
      ..declareEndpoint('b', FMComponentKind.button, base)
      ..registerEndpoints('ab', ['a', 'b']);
    final errors = <Object>[];
    Widget tree(String scope, Map<String, String> explicit) => FMEngineScope(
      engineId: scope,
      child: FMEngineDomainScope(graph: graph, anchor: 'a', registry: registry,
        appDefault: 'base', memberExplicit: explicit,
        onError: (error, stack) => errors.add(error), child: const SizedBox()));
    await tester.pumpWidget(tree('target', {}));
    await tester.pump();
    await tester.pump();
    expect(graph.engineOfEndpoint('a'), same(target));
    expect(graph.engineOfEndpoint('b'), same(target));
    await tester.pumpWidget(tree('base', {'a': 'base', 'b': 'target'}));
    await tester.pump();
    expect(errors, hasLength(1));
    expect(graph.engineOfEndpoint('a'), same(target));
    await tester.pumpWidget(tree('base', {}));
    await tester.pump();
    await tester.pump();
    expect(graph.engineOfEndpoint('b'), same(base));
    await tester.pumpWidget(const SizedBox());
  });
}
