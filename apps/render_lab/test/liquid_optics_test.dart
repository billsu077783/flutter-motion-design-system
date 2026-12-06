import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/preview/liquid_optics_preview.dart';

void main(){
  testWidgets('live optics samples scene and distinguishes routes',(tester) async {
    await tester.runAsync(() async {
      final program=await ui.FragmentProgram.fromAsset('shaders/liquid_optics.frag');
      final shader=program.fragmentShader();
      final cProgram=await ui.FragmentProgram.fromAsset('shaders/liquid_optics_c.frag');
      final cShader=cProgram.fragmentShader();
      final c2Program=await ui.FragmentProgram.fromAsset('shaders/liquid_optics_c2.frag');
      final c2Shader=c2Program.fragmentShader();
      final scene=await fmLiquidOpticsScene(dark:false,grid:true);
      Future<List<int>> render(double route,double refraction,double specular,{double tuning=.7}) async {
        final recorder=ui.PictureRecorder();
        FMLiquidOpticsPainter(route==3?c2Shader:route==2?cShader:shader,scene,route:route,distance:.34,blend:.17,
          radius:.23,height:.19,ior:1.46,roughness:.08,refraction:refraction,
          specular:specular,absorption:(.035,.55,2.6),shape:1,bodyDepth:tuning,softHighlight:tuning,internalBend:tuning)
          .paint(Canvas(recorder),const Size(160,100));
        final picture=recorder.endRecording();
        try {
          final image=await picture.toImage(160,100);
          try {
            final data=(await image.toByteData())!;
            return data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes).toList();
          } finally {image.dispose();}
        } finally {picture.dispose();}
      }
      try {
        final a=await render(0,1,1);
        final b=await render(1,1,1);
        final noRefraction=await render(0,0,1);
        final noSpecular=await render(0,1,0);
        expect(a,isNot(equals(b)));
        expect(a,isNot(equals(noRefraction)));
        expect(a,isNot(equals(noSpecular)));
        expect(a[3],255);
        expect(a[(50*160+80)*4+3],255);
        expect(await render(0,1,1),equals(a));
        final c=await render(2,1,1);
        expect(c,isNot(equals(b)));
        expect(c,isNot(equals(await render(2,0,1))));
        expect(c,isNot(equals(await render(2,1,0))));
        expect(c[3],255);
        expect(c[(50*160+80)*4+3],255);
        expect(await render(2,1,1),equals(c));
        final neutral=await render(3,1,1,tuning:0);
        var maxDelta=0;
        for(var i=0;i<c.length;i++){
          final delta=(neutral[i]-c[i]).abs();
          if(delta>maxDelta)maxDelta=delta;
        }
        expect(maxDelta,lessThanOrEqualTo(2));
        final tuned=await render(3,1,1);
        expect(tuned,isNot(equals(c)));
        expect(tuned,isNot(equals(await render(3,0,1))));
        expect(tuned,isNot(equals(await render(3,1,0))));
        // Outside the silhouette and contact band are unaffected.
        for(var i=0;i<4;i++){expect(tuned[i],c[i]);}
        expect(await render(3,1,1),equals(tuned));
      } finally {shader.dispose();cShader.dispose();c2Shader.dispose();scene.dispose();}
    });
  });
}
