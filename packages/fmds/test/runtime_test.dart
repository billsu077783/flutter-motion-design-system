import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';

class TestRenderer implements FMComponentRenderer {
  TestRenderer({this.fail = false});
  final bool fail;
  int attaches = 0, detaches = 0, disposals = 0;
  FMComponentState? state;
  @override
  void attach() { attaches++; }
  @override
  void update(FMComponentState state, FMParameters parameters) {
    if (fail) throw StateError('test failure');
    this.state = state;
  }
  @override
  Size measure(BoxConstraints constraints, Size contentSize) => contentSize;
  @override
  void paint(Canvas canvas, Size size) {}
  @override
  void detach() { detaches++; }
  @override
  void dispose() { disposals++; }
}

class TestEngine implements FMEngine {
  TestEngine(this.renderer);
  final TestRenderer renderer;
  @override
  final manifest = FMEngineManifest(id: 'test', version: '1',
      components: {FMComponentKind.button});
  @override
  Future<void> initialize() async {}
  @override
  FMComponentRenderer createRenderer(FMComponentKind kind) => renderer;
  @override
  void dispose() {}
}

class DeferredTestEngine extends TestEngine {
  DeferredTestEngine(super.renderer);
  final ready = Completer<void>();
  @override
  Future<void> initialize() => ready.future;
}

class AnimatedTestRenderer extends TestRenderer implements FMAnimatedRenderer {
  int frames = 0;
  @override
  bool get needsFrame => frames < 3;
  @override
  void advance(double seconds) { frames++; }
}

void main() {
  testWidgets('requesting current engine cancels pending replacement', (tester) async {
    final old = TestEngine(TestRenderer());
    final target = DeferredTestEngine(TestRenderer());
    final runtime = FMComponentRuntime(kind: FMComponentKind.button, engine: old);
    addTearDown(runtime.dispose);
    final pending = runtime.switchEngine(target);
    expect(await runtime.switchEngine(old), isTrue);
    target.ready.complete();
    await tester.pump();
    expect(await pending, isFalse);
    expect(runtime.engine, same(old));
    expect(target.renderer.attaches, 0);
  });

  testWidgets('disposal during renderer configuration releases prepared renderer', (tester) async {
    final old = TestEngine(TestRenderer());
    final target = TestEngine(TestRenderer());
    late FMComponentRuntime runtime;
    runtime = FMComponentRuntime(kind: FMComponentKind.button, engine: old,
      configureRenderer: (renderer) {
        if (identical(renderer, target.renderer)) runtime.dispose();
      });
    addTearDown(runtime.dispose);
    final pending = runtime.switchEngine(target);
    await tester.pump();
    await tester.pump();
    expect(await pending, isFalse);
    expect(old.renderer.disposals, 1);
    expect(target.renderer.disposals, 1);
  });

  testWidgets('async switch retains active renderer and transfers latest state', (tester) async {
    final first = TestRenderer();
    final next = DeferredTestEngine(TestRenderer());
    final runtime = FMComponentRuntime(kind: FMComponentKind.button, engine: TestEngine(first));
    addTearDown(runtime.dispose);
    final switching = runtime.switchEngine(next);
    runtime.update(const FMComponentState(selected: true), const FMParameters());
    expect(first.disposals, 0);
    expect(next.renderer.attaches, 0);
    next.ready.complete();
    await tester.pump();
    await tester.pump();
    expect(await switching, isTrue);
    expect(next.renderer.state?.selected, isTrue);
    expect(first.disposals, 1);
  });

  testWidgets('latest async switch wins and disposed runtime cancels pending switch', (tester) async {
    final first = TestRenderer();
    final slow = DeferredTestEngine(TestRenderer());
    final fast = DeferredTestEngine(TestRenderer());
    final runtime = FMComponentRuntime(kind: FMComponentKind.button, engine: TestEngine(first));
    addTearDown(runtime.dispose);
    final older = runtime.switchEngine(slow);
    final newer = runtime.switchEngine(fast);
    fast.ready.complete();
    await tester.pump();
    await tester.pump();
    expect(await newer, isTrue);
    slow.ready.complete();
    expect(await older, isFalse);
    expect(slow.renderer.attaches, 0);
    final pending = DeferredTestEngine(TestRenderer());
    final cancelled = runtime.switchEngine(pending);
    runtime.dispose();
    pending.ready.complete();
    expect(await cancelled, isFalse);
    expect(pending.renderer.attaches, 0);
  });

  test('async initialization failure retains current renderer', () async {
    final first = TestRenderer();
    final next = DeferredTestEngine(TestRenderer());
    final runtime = FMComponentRuntime(kind: FMComponentKind.button, engine: TestEngine(first));
    addTearDown(runtime.dispose);
    final switching = runtime.switchEngine(next);
    final assertion = expectLater(switching, throwsStateError);
    next.ready.completeError(StateError('initialization failed'));
    await assertion;
    expect(first.disposals, 0);
    expect(next.renderer.attaches, 0);
  });
  testWidgets('FMButton forwards tap and release to runtime', (tester) async {
    final renderer = TestRenderer();
    final runtime = FMComponentRuntime(kind: FMComponentKind.button,
        engine: TestEngine(renderer));
    var taps = 0;
    await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr,
      child: Center(child: FMButton(runtime: runtime, onPressed: () { taps++; },
        child: const SizedBox(width: 100, height: 50)))));
    await tester.tap(find.byType(FMButton));
    await tester.pump();
    expect(taps, 1);
    expect(renderer.state?.pressed, isFalse);
    await tester.pumpWidget(const SizedBox());
    runtime.dispose();
  });

  testWidgets('runtime ticker stops after renderer settles', (tester) async {
    final renderer = AnimatedTestRenderer();
    final runtime = FMComponentRuntime(kind: FMComponentKind.button,
        engine: TestEngine(renderer), vsync: tester);
    addTearDown(runtime.dispose);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(renderer.frames, 3);
    expect(runtime.needsFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 16));
    expect(renderer.frames, 3);
  });

  test('runtime preserves state across replacement and releases old renderer', () {
    final first = TestRenderer();
    final second = TestRenderer();
    final runtime = FMComponentRuntime(kind: FMComponentKind.button,
        engine: TestEngine(first));
    runtime.update(const FMComponentState(pressed: true), const FMParameters());
    runtime.replaceEngine(TestEngine(second));
    expect(second.state?.pressed, isTrue);
    expect(first.detaches, 1);
    expect(first.disposals, 1);
    expect(runtime.measure(const BoxConstraints(maxWidth: 20), const Size(50, 10)), const Size(20, 10));
    runtime.dispose();
    runtime.dispose();
    expect(second.disposals, 1);
  });

  test('failed replacement preserves previous renderer', () {
    final first = TestRenderer();
    final failed = TestRenderer(fail: true);
    final runtime = FMComponentRuntime(kind: FMComponentKind.button,
        engine: TestEngine(first));
    expect(() => runtime.replaceEngine(TestEngine(failed)), throwsStateError);
    expect(failed.disposals, 1);
    expect(first.disposals, 0);
    runtime.update(const FMComponentState(selected: true), const FMParameters());
    expect(first.state?.selected, isTrue);
    runtime.dispose();
  });
}
