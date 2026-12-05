import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/preview/liquid_material.dart';
import 'package:fmds_render_lab/preview/liquid_material_painter.dart';
import 'package:fmds_render_lab/preview/liquid_preview.dart';

Future<List<int>> pixels(CustomPainter painter) async {
  final recorder=ui.PictureRecorder();
  painter.paint(Canvas(recorder),const Size(160,100));
  final picture=recorder.endRecording();
  try {
    final image=await picture.toImage(160,100);
    try {
      final bytes=(await image.toByteData())!;
      return bytes.buffer.asUint8List(bytes.offsetInBytes,bytes.lengthInBytes).toList();
    } finally {image.dispose();}
  } finally {picture.dispose();}
}
void main() {
  test('presets immutable and controls validated',(){
    final r=FMLiquidMaterial.reference;
    expect(FMLiquidMaterial.presets.length,4);
    expect(r.copyWith(rim:0,opacity:.5).opacity,.5);
    expect(r.opacity,1);
    expect(()=>r.copyWith(rim:double.nan),throwsArgumentError);
    expect(()=>r.copyWith(falloff:0),throwsArgumentError);
    expect(()=>r.copyWith(highlight:3),throwsArgumentError);
    expect(()=>r.copyWith(opacity:-1),throwsArgumentError);
    expect(()=>FMLiquidMaterial.presets.clear(),throwsUnsupportedError);
  });
  testWidgets('reference matches E01; opacity and preset uniforms work',(tester) async {
    await tester.runAsync(() async {
      final a=(await ui.FragmentProgram.fromAsset('shaders/liquid_e01.frag')).fragmentShader();
      final b=(await ui.FragmentProgram.fromAsset('shaders/liquid_e02.frag')).fragmentShader();
      try {
        final r=FMLiquidMaterial.reference;
        for(final dark in [false,true]){
          for(final distance in [.15,.42,.75]){
            final x=await pixels(FMLiquidPainter(a,distance,.16,.19,dark));
            final y=await pixels(FMLiquidMaterialPainter(b,distance,.16,.19,dark,r));
            var maxDelta=0;
            for(var i=0;i<x.length;i++){
              final delta=(x[i]-y[i]).abs();
              if(delta>maxDelta) maxDelta=delta;
            }
            expect(maxDelta,lessThanOrEqualTo(2));
          }
        }
        Future<List<int>> draw(FMLiquidMaterial m)=>pixels(FMLiquidMaterialPainter(b,.15,.16,.19,true,m));
        const center=(50*160+80)*4;
        final reference=await draw(r);
        final amber=await draw(FMLiquidMaterial.amber.copyWith(opacity:1));
        expect(amber[center],greaterThan(reference[center]+30));
        expect(amber[center+3],reference[center+3]);
        final half=await draw(r.copyWith(opacity:.5));
        expect(half[center+3],closeTo(128,2));
        expect(half[center],closeTo(reference[center]/2,2));
        final zero=await draw(r.copyWith(opacity:0));
        expect(zero.every((v)=>v==0),isTrue);
      } finally {a.dispose();b.dispose();}
    });
  });
}
