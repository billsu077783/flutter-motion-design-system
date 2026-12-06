import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/preview/metal_preview.dart';

Future<List<int>> pixels(FMMetalPainter painter) async {
  final recorder=ui.PictureRecorder();
  painter.paint(Canvas(recorder),const Size(160,100));
  final picture=recorder.endRecording();
  try{
    final image=await picture.toImage(160,100);
    try{
      final b=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
      return b.buffer.asUint8List(b.offsetInBytes,b.lengthInBytes).toList();
    }finally{image.dispose();}
  }finally{picture.dispose();}
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('real metal shader: opaque conductor, neutral route, directional reflection',() async {
    final program=await ui.FragmentProgram.fromAsset('shaders/metal_e01.frag');
    final a=program.fragmentShader(),b=program.fragmentShader();
    addTearDown(a.dispose);addTearDown(b.dispose);
    for(final shape in [0.0,1.0]){
      for(final preset in FMMetalPreset.values){
        final base=await pixels(FMMetalPainter(a,preset:preset,brushed:false,shape:shape));
        final neutral=await pixels(FMMetalPainter(b,preset:preset,brushed:true,grain:0,shape:shape));
        final directional=await pixels(FMMetalPainter(b,preset:preset,brushed:true,shape:shape));
        expect(neutral,orderedEquals(base));
        expect(directional,isNot(orderedEquals(base)));
        expect(directional.take(4),orderedEquals(base.take(4)));
        expect(directional.length,160*100*4);
        expect(List.generate(160*100,(i)=>directional[i*4+3]),everyElement(255));
        final turned=await pixels(FMMetalPainter(b,preset:preset,brushed:true,angle:1.2,shape:shape));
        expect(turned,isNot(orderedEquals(directional)));
        final lighting=await pixels(FMMetalPainter(a,preset:preset,brushed:false,lightRotation:1.1,shape:shape));
        expect(lighting,isNot(orderedEquals(base)));
        expect(await pixels(FMMetalPainter(a,preset:preset,brushed:false,shape:shape)),orderedEquals(base));
      }
    }
    final chrome=await pixels(FMMetalPainter(a,preset:FMMetalPreset.chrome,brushed:false));
    final gold=await pixels(FMMetalPainter(a,preset:FMMetalPreset.gold,brushed:false));
    expect(gold,isNot(orderedEquals(chrome)));
    final white=await pixels(FMMetalPainter(a,preset:FMMetalPreset.chrome,brushed:false,background:1));
    expect(white.take(3),everyElement(255));
    // Interior stays opaque and independent of the selected backdrop.
    final center=(50*160+80)*4;
    expect(white.sublist(center,center+4),orderedEquals(chrome.sublist(center,center+4)));
  });
}
