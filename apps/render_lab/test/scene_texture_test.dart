import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/fmds/scene_texture.dart';

Future<ui.Image> image() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(const ui.Rect.fromLTWH(0,0,4,4), ui.Paint()..color = const ui.Color(0xffff0000));
  final picture = recorder.endRecording();
  try { return await picture.toImage(4,4); } finally { picture.dispose(); }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('owned textures survive source release and dispose idempotently', () async {
    final source = await image();
    final textures = FMSceneTextures(source, source, source);
    source.dispose();
    expect(textures.scene.width, 4);
    expect(await textures.scene.toByteData(), isNotNull);
    textures.dispose();
    textures.dispose();
  });
  test('background crop preserves expected pixels', () async {
    final source = await image();
    try {
      final crop = await fmCropScene(source, const ui.Rect.fromLTWH(1,1,2,2), 2,2);
      try {
        final bytes = (await crop.toByteData())!;
        expect(bytes.getUint32(0), 0xff0000ff);
        expect(crop.width, 2);
      } finally { crop.dispose(); }
      await expectLater(fmCropScene(source, const ui.Rect.fromLTWH(-1,0,2,2),2,2), throwsArgumentError);
    } finally { source.dispose(); }
  });
}
