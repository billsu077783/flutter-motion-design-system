import 'package:flutter/material.dart';
import 'package:fmds/fmds.dart';
import 'preview_shell.dart';

class _ProbeEngine implements FMEngine {
  _ProbeEngine(this.id, this.color, {this.fail = false});
  final String id;
  final Color color;
  final bool fail;
  @override
  FMEngineManifest get manifest => FMEngineManifest(id: id, version: 'test',
      components: {FMComponentKind.button});
  @override
  Future<void> initialize() async {}
  @override
  FMComponentRenderer createRenderer(FMComponentKind kind) {
    if (fail) throw StateError('Injected renderer failure');
    return _ProbeRenderer(color);
  }
  @override
  void dispose() {}
}

class _ProbeRenderer implements FMComponentRenderer {
  _ProbeRenderer(this.color);
  final Color color;
  FMComponentState state = const FMComponentState();
  @override
  void attach() {}
  @override
  void detach() {}
  @override
  void dispose() {}
  @override
  Size measure(BoxConstraints constraints, Size contentSize) => contentSize;
  @override
  void update(FMComponentState state, FMParameters parameters) {
    this.state = state;
  }
  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10));
    canvas.drawRRect(rect, Paint()..color = color.withAlpha(
      !state.enabled ? 45 : state.pressed ? 220 : 110));
    canvas.drawRRect(rect, Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = state.focused ? 2 : 1);
  }
}

class FMRuntimePreview extends StatefulWidget {
  const FMRuntimePreview({super.key});
  @override
  State<FMRuntimePreview> createState() => _FMRuntimePreviewState();
}

class _FMRuntimePreviewState extends State<FMRuntimePreview> {
  final a = _ProbeEngine('probe-a', const Color(0xff429eac));
  final b = _ProbeEngine('probe-b', const Color(0xff9874cf));
  final failure = _ProbeEngine('failure', Colors.red, fail: true);
  final graph = FMEngineDomainGraph();
  final registry = FMEngineRegistry();
  late final List<FMComponentRuntime> runtimes;
  final counts = List<int>.filled(8, 0);
  final logs = <String>[];
  bool alternate = false, enabled = true;
  @override
  void initState() {
    super.initState();
    registry.register(a);
    registry.register(b);
    runtimes = List.generate(8, (i) => FMComponentRuntime(
      kind: FMComponentKind.button, engine: i == 1 || i == 7 ? b : a));
    for (var i = 3; i < 6; i++) {
      graph.declareEndpoint('node-$i', FMComponentKind.button, a);
      graph.mountEndpoint('node-$i', runtimes[i]);
    }
    graph.registerEndpoints('ab', ['node-3', 'node-4']);
    graph.registerEndpoints('bc', ['node-4', 'node-5']);
  }
  void log(String value) {
    if (!mounted) return;
    setState(() {
      logs.insert(0, value);
      if (logs.length > 8) logs.removeLast();
    });
  }
  Future<void> run(String name, Future<bool> Function() action) async {
    try {
      final result = await action();
      log('$name: ${result ? "committed" : "cancelled"}');
    } catch (error) {
      log('$name: $error');
    }
  }
  @override
  void dispose() {
    for (final runtime in runtimes) {
      runtime.dispose();
    }
    a.dispose();
    b.dispose();
    failure.dispose();
    super.dispose();
  }
  Widget probe(int i, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: 56, child: FMButton(runtime: runtimes[i],
          onPressed: i == 2 && !enabled ? null : () => setState(() => counts[i]++),
          child: Center(child: Text('$label / ${counts[i]}')))),
        const SizedBox(height: 6),
        AnimatedBuilder(animation: runtimes[i], builder: (context, child) =>
          Text(runtimes[i].engine.manifest.id, textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xff91a2b6), fontSize: 12))),
      ]);
  Widget pair(Widget left, Widget right) => Row(children: [
    Expanded(child: left), const SizedBox(width: 12), Expanded(child: right)]);
  Widget panel(String title, String detail, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xff101b26),
      border: Border.all(color: const Color(0xff293746)), borderRadius: BorderRadius.circular(10)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: const TextStyle(color: Color(0xff78e4d0), fontWeight: FontWeight.w600)),
      const SizedBox(height: 6), Text(detail, style: const TextStyle(color: Color(0xff91a2b6))),
      const SizedBox(height: 16), ...children,
    ]));
  Widget control(String label, VoidCallback action) => OutlinedButton(onPressed: action, child: Text(label));
  @override
  Widget build(BuildContext context) => FMPreviewShell(
    section: '03 / RUNTIME VALIDATION', title: 'Engine Runtime Lab',
    subtitle: 'M1-05 / LIVE CONTRACT TEST / GALLERY-ONLY PROBE ENGINES',
    back: control('< INDEX', () => Navigator.of(context).maybePop()),
    children: [
      panel('01 / Independent selection', 'Independent components use different engine instances.',
        [pair(probe(0, 'A'), probe(1, 'B'))]),
      panel('02 / Scope & explicit override', 'A inherits the scope; B explicitly selects probe-b.',
        [FMEngineScope(engineId: alternate ? 'probe-b' : 'probe-a',
          child: pair(
            FMEngineBinding(runtime: runtimes[6], registry: registry, appDefault: 'probe-a',
              onError: (e, s) => log('$e'), child: probe(6, 'Inherited')),
            FMEngineBinding(runtime: runtimes[7], registry: registry, appDefault: 'probe-a',
              engineId: 'probe-b', onError: (e, s) => log('$e'), child: probe(7, 'Explicit')))),
          const SizedBox(height: 12),
          control('Toggle parent scope', () => setState(() => alternate = !alternate))]),
      panel('03 / Runtime switch', 'Tap to increment. Switch engine without replacing the runtime.',
        [probe(2, 'Action'), const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            control('Probe A', () => run('Independent A', () => runtimes[2].switchEngine(a))),
            control('Probe B', () => run('Independent B', () => runtimes[2].switchEngine(b))),
            control(enabled ? 'Disable' : 'Enable', () => setState(() => enabled = !enabled)),
          ])]),
      panel('04 / Domain transaction', 'A — B — C / transitive strong relationship',
        [Row(children: [for (var i = 3; i < 6; i++) ...[
          if (i != 3) const Padding(padding: EdgeInsets.symmetric(horizontal: 5), child: Text('—')),
          Expanded(child: probe(i, ['A','B','C'][i-3])),
        ]]), const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          control('Domain A', () => run('Domain A', () => graph.switchEndpointDomain('node-3', a))),
          control('Domain B', () => run('Domain B', () => graph.switchEndpointDomain('node-3', b))),
        ])]),
      panel('05 / Conflict & rollback', 'Actual runtime errors and transaction results.',
        [Wrap(spacing: 8, runSpacing: 8, children: [
          control('Reject individual switch', () => run('Individual', () => runtimes[3].switchEngine(
            identical(runtimes[3].engine, a) ? b : a))),
          control('Inject failure', () => run('Rollback', () => graph.switchEndpointDomain('node-3', failure))),
        ]), const SizedBox(height: 12),
        for (final entry in logs) Padding(padding: const EdgeInsets.only(bottom: 6),
          child: Text(entry, style: const TextStyle(fontSize: 12))),
        if (logs.isEmpty) const Text('Ready for validation.')]),
    ]);
}
