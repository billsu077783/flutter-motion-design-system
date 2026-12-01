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
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Independent B: committed'), 300);
    expect(find.text('Independent B: committed'), findsOneWidget);
  });
}
