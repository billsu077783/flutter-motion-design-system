import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';

Future<ui.Image> _scene() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawColor(const ui.Color(0xff254568), ui.BlendMode.src);
  canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 160, 200),
      ui.Paint()..color = const ui.Color(0xffc69c68));
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(320, 200);
  } finally {
    picture.dispose();
  }
}

Future<Uint8List> _render(FMGlassRenderer renderer, ui.Size size) async {
  final recorder = ui.PictureRecorder();
  renderer.paint(ui.Canvas(recorder), size);
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(size.width.toInt(), size.height.toInt());
    try {
      final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      return Uint8List.fromList(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

int _alpha(Uint8List pixels, ui.Size size, int x, int y) =>
    pixels[(y * size.width.toInt() + x) * 4 + 3];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('M2-06 visual matrix: geometry, theme, state and quality round trips', () async {
    final engine=FMGlassEngine(shaderAsset:'shaders/component_glass.frag');
    addTearDown(engine.dispose);
    await engine.initialize();
    final renderer=engine.createRenderer(FMComponentKind.button)..attach();
    addTearDown(renderer.dispose);
    final source=await _scene();
    addTearDown(source.dispose);
    final alternateRecorder=ui.PictureRecorder();
    ui.Canvas(alternateRecorder).drawColor(const ui.Color(0xffd1e8f0),ui.BlendMode.src);
    final alternatePicture=alternateRecorder.endRecording();
    final alternate=await alternatePicture.toImage(320,200);
    alternatePicture.dispose();
    addTearDown(alternate.dispose);
    final light=FMSceneTextures(source,source,source);
    final dark=FMSceneTextures(alternate,alternate,source);
    addTearDown(light.dispose);addTearDown(dark.dispose);
    const normal=FMComponentState();
    const high=FMParameters(reducedMotion:true);
    for(final viewport in [const ui.Size(320,200),const ui.Size(320,320),
      const ui.Size(200,250),const ui.Size(360,150)]){
      renderer.geometry=FMGlassGeometry.fromLayout(viewport,
        ui.Size(viewport.width*.70,viewport.height*.30),20);
      renderer.setSceneTextures(light);
      renderer.update(normal,high);
      final reference=await _render(renderer,viewport);
      final centerX=viewport.width.toInt()~/2,centerY=viewport.height.toInt()~/2;
      expect(_alpha(reference,viewport,centerX,centerY),255,reason:'center $viewport');
      expect(_alpha(reference,viewport,0,0),lessThan(8),reason:'exterior $viewport');
      for(var round=0;round<3;round++){
        renderer.setSceneTextures(dark,dark:true);
        expect(await _render(renderer,viewport),isNot(orderedEquals(reference)));
        renderer.setSceneTextures(light,dark:false);
        expect(await _render(renderer,viewport),orderedEquals(reference),
          reason:'theme restore $viewport round $round');
      }
      renderer.update(const FMComponentState(enabled:false),high);
      expect(await _render(renderer,viewport),isNot(orderedEquals(reference)));
      renderer.update(const FMComponentState(pressed:true),high);
      expect(await _render(renderer,viewport),isNot(orderedEquals(reference)));
      for(final quality in [FMQuality.medium,FMQuality.low]){
        renderer.update(normal,FMParameters(quality:quality,reducedMotion:true));
        final degraded=await _render(renderer,viewport);
        expect(_alpha(degraded,viewport,centerX,centerY),greaterThan(100));
        expect(_alpha(degraded,viewport,0,0),lessThan(8));
        renderer.update(normal,high);
        expect(await _render(renderer,viewport),orderedEquals(reference),
          reason:'quality restore $quality $viewport');
      }
      renderer.detach();
      expect((await _render(renderer,viewport)).every((v)=>v==0),isTrue);
      renderer.attach();renderer.setSceneTextures(light);renderer.update(normal,high);
      expect(await _render(renderer,viewport),orderedEquals(reference),
        reason:'reattach $viewport');
    }
  });
}
