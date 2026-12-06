import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';
import 'package:fmds_render_lab/preview/liquid_optics_preview.dart';
import 'package:fmds_render_lab/preview/liquid_comparison_scene.dart';

Future<List<int>> pixels(void Function(Canvas,Size) draw) async {
  final r=ui.PictureRecorder();
  draw(Canvas(r),const Size(160,100));
  final p=r.endRecording();
  try{
    final image=await p.toImage(160,100);
    try{final b=(await image.toByteData())!;return b.buffer.asUint8List(b.offsetInBytes,b.lengthInBytes).toList();}
    finally{image.dispose();}
  }finally{p.dispose();}
}
void main(){
  testWidgets('package runtime matches frozen C2 lab on different scenes',(tester) async {
    await tester.runAsync(() async {
      final e=FMLiquidEngine();
      await e.initialize();
      final r=e.createRenderer(FMComponentKind.button)..attach();
      final shader=(await ui.FragmentProgram.fromAsset('shaders/liquid_optics_c2.frag')).fragmentShader();
      try{
        for(final kind in [FMLiquidScene.white,FMLiquidScene.black,FMLiquidScene.checker,FMLiquidScene.artwork]){
          final image=await fmLiquidComparisonScene(kind);
          try{
            r.setScene(image);
            for(final m in [FMLiquidMaterial.water,FMLiquidMaterial.gel,FMLiquidMaterial.amber]){
              const g=FMLiquidGeometry.reference;
              r.configure(material:m,geometry:g);
              final a=await pixels(FMLiquidOpticsPainter(shader,image,route:3,
                distance:g.distance,blend:g.blend,radius:g.radius,height:m.height,ior:m.ior,
                roughness:m.roughness,refraction:m.refraction,specular:m.specular,
                absorption:m.absorption,shape:1,bodyDepth:m.bodyDepth,
                softHighlight:m.softHighlight,internalBend:m.internalBend).paint);
              final b=await pixels(r.paint);
              var maxDelta=0;
              for(var i=0;i<a.length;i++){final delta=(a[i]-b[i]).abs();if(delta>maxDelta)maxDelta=delta;}
              expect(maxDelta,lessThanOrEqualTo(2),reason:kind.name);
            }
          }finally{image.dispose();}
        }
      }finally{shader.dispose();r.dispose();e.dispose();}
    });
  });
}
