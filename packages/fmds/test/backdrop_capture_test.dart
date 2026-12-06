import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';

void main() {
  testWidgets('capture excludes foreground sibling and releases resources', (tester) async {
    final key = GlobalKey();
    final capture = FMBackdropCapture(key);
    await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr,
      child: Center(child: SizedBox(width: 40, height: 40, child: Stack(
        fit: StackFit.expand, children: [
          RepaintBoundary(key: key, child: const ColoredBox(color: Color(0xffff0000))),
          const ColoredBox(color: Color(0xff0000ff)),
        ],
      )))));
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(const Color(0xffffffff), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final environment = await picture.toImage(4,4);
      picture.dispose();
      try {
        final result = await capture.capture(environment: environment, sigma: 0);
        expect(result, isNotNull);
        try {
          final bytes = (await result!.scene.toByteData())!;
          expect(bytes.getUint32(0), 0xff0000ff);
        } finally { result?.dispose(); }
        final cropped = await capture.capture(environment: environment, sigma: 0,
          pixelRatio: 2, region: const Rect.fromLTWH(5, 6, 10, 12));
        expect(cropped, isNotNull);
        try {
          expect(cropped!.scene.width, 20);
          expect(cropped.scene.height, 24);
          expect((await cropped.scene.toByteData())!.getUint32(0), 0xff0000ff);
        } finally { cropped?.dispose(); }
        await expectLater(capture.capture(environment: environment, sigma: 0,
          region: const Rect.fromLTWH(-1, 0, 10, 10)), throwsArgumentError);
        capture.dispose();
        await expectLater(capture.capture(environment: environment, sigma: 0), throwsStateError);
      } finally { environment.dispose(); capture.dispose(); }
    });
  });
}
