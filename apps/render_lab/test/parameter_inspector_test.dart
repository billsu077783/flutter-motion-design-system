import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/preview/preview_chevron.dart';
import 'package:fmds_render_lab/preview/parameter_inspector.dart';

void main() {
  testWidgets('inspector builds from descriptors and emits changes', (tester) async {
    String? changed;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: FMParameterInspector(
      title: 'Material', parameters: const [FMNumericParameter('blur', 'Blur', 0, 18, 5, 36)],
      values: const {}, onChanged: (id, value) => changed = id,
    ))));
    expect(find.byType(FMPreviewChevron), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
    await tester.tap(find.text('Material'));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(Slider)));
    expect(changed, 'blur');
  });
}
