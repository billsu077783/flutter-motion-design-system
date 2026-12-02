import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/main.dart';
import 'package:fmds_render_lab/preview/runtime_preview.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(1280, 900)]) {
    testWidgets('catalog layout and runtime navigation at ${size.width}', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const FMDSApp());
      await tester.pumpAndSettle();
      expect(find.text('Glass'), findsOneWidget);
      final planned = find.byKey(const ValueKey('catalog-Input'));
      await tester.scrollUntilVisible(planned, 200);
      await tester.ensureVisible(planned);
      await tester.pumpAndSettle();
      expect(tester.widget<InkWell>(planned).onTap, isNull);
      final entry = find.byKey(const ValueKey('catalog-Engine Runtime Lab'));
      await tester.scrollUntilVisible(entry, 200);
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      expect(entry.hitTestable(), findsOneWidget);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(FMRuntimePreview), findsOneWidget);
      expect(tester.takeException(), isNull);
      final back = find.text('< INDEX');
      await tester.ensureVisible(back);
      await tester.pumpAndSettle();
      expect(back.hitTestable(), findsOneWidget);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(FMDSIndex), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
