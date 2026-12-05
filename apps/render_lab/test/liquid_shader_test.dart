import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:fmds_render_lab/preview/liquid_preview.dart';

void main() {
  testWidgets('liquid shader merges and separates center coverage', (tester) async {
    await tester.runAsync(() async {
      final program = await ui.FragmentProgram.fromAsset('shaders/liquid_e01.frag');
      final shader = program.fragmentShader();
      try {
        Future<int> alpha(double separation) async {
          final recorder = ui.PictureRecorder();
          FMLiquidPainter(shader, separation, .16, .19, true)
            .paint(Canvas(recorder), const Size(160,100));
          final picture = recorder.endRecording();
          try {
            final image = await picture.toImage(160,100);
            try {
              final bytes = (await image.toByteData())!;
              return bytes.getUint8((50*160+80)*4+3);
            } finally { image.dispose(); }
          } finally { picture.dispose(); }
        }
        expect(await alpha(.15), greaterThan(240));
        expect(await alpha(.75), lessThan(8));
      } finally { shader.dispose(); }
    });
  });
}
