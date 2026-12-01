import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/preview/runtime_preview.dart';

void main() {
  testWidgets('runtime preview opens and switches an independent engine', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FMRuntimePreview()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final control = find.text('Probe B');
    await tester.scrollUntilVisible(control, 300);
    await tester.ensureVisible(control);
    await tester.pumpAndSettle();
    expect(control.hitTestable(), findsOneWidget);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final result = find.text('Independent B: committed');
    await tester.scrollUntilVisible(result, 200);
    await tester.ensureVisible(result);
    await tester.pumpAndSettle();
    expect(find.text('Independent B: committed'), findsOneWidget);
  });
}
