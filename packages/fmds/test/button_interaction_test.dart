import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';
import 'runtime_test.dart' show TestEngine, TestRenderer;

void main() {
  testWidgets('button disabled state blocks activation and survives engine replacement', (tester) async {
    final first = TestRenderer();
    final second = TestRenderer();
    final runtime = FMComponentRuntime(kind: FMComponentKind.button, engine: TestEngine(first));
    var taps = 0;
    Widget host(bool enabled) => MaterialApp(
      home: Center(child: FMButton(runtime: runtime,
        onPressed: enabled ? () { taps++; } : null,
        child: const SizedBox(width: 100, height: 50))));
    await tester.pumpWidget(host(true));
    await tester.tap(find.byType(FMButton));
    await tester.pump();
    expect(taps, 1);
    await tester.pumpWidget(host(false));
    expect(first.state?.enabled, isFalse);
    runtime.replaceEngine(TestEngine(second));
    await tester.pump();
    expect(second.state?.enabled, isFalse);
    await tester.tap(find.byType(FMButton));
    await tester.pump();
    expect(taps, 1);
    await tester.pumpWidget(host(true));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(second.state?.focused, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taps, 2);
    await tester.pumpWidget(const SizedBox());
    runtime.dispose();
  });
}
