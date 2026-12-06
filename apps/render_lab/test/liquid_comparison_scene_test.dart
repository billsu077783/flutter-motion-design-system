import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/preview/liquid_comparison_scene.dart';
import 'package:fmds_render_lab/preview/liquid_optics_preview.dart';

Future<List<int>> bytes(ui.Image image) async {
  final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
  return data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes).toList();
}

void main(){
  testWidgets('comparison scenes are opaque and distinct; pure colors exact',(tester) async {
    await tester.runAsync(() async {
      final samples=<List<int>>[];
      for(final scene in FMLiquidScene.values.skip(FMLiquidScene.white.index)){
        final image=await fmLiquidComparisonScene(scene);
        try{
          expect(image.width,640);
          expect(image.height,400);
          final pixels=await bytes(image);
          for(var i=0;i<pixels.length;i+=4){
            if(pixels[i+3]!=255) fail('Nonopaque pixel in ${scene.name}');
            if(scene==FMLiquidScene.white||scene==FMLiquidScene.black){
              final expected=scene==FMLiquidScene.white?255:0;
              if(pixels[i]!=expected||pixels[i+1]!=expected||pixels[i+2]!=expected){
                fail('Incorrect solid color in ${scene.name}');
              }
            }
          }
          for(final previous in samples){expect(pixels,isNot(equals(previous)));}
          samples.add(pixels);
          if(scene!=FMLiquidScene.white&&scene!=FMLiquidScene.black){
            final first=pixels.take(3).toList();
            var different=false;
            for(var i=4;i<pixels.length;i+=4){
              if(pixels[i]!=first[0]||pixels[i+1]!=first[1]||pixels[i+2]!=first[2]){
                different=true;break;
              }
            }
            expect(different,isTrue,reason:scene.name);
          }
        }finally{image.dispose();}
      }
    });
  });

  testWidgets('C and C2 use the selected real scene with identical exterior',(tester) async {
    await tester.runAsync(() async {
      final c=(await ui.FragmentProgram.fromAsset('shaders/liquid_optics_c.frag')).fragmentShader();
      final c2=(await ui.FragmentProgram.fromAsset('shaders/liquid_optics_c2.frag')).fragmentShader();
      Future<List<int>> render(ui.Image scene,double route,double refraction) async {
        final recorder=ui.PictureRecorder();
        FMLiquidOpticsPainter(route==2?c:c2,scene,route:route,distance:.43,
          blend:.13,radius:.20,height:.12,ior:1.333,roughness:.08,
          refraction:refraction,specular:1,absorption:(.025,.012,.006),shape:1,
          bodyDepth:.65,softHighlight:.65,internalBend:.70)
          .paint(Canvas(recorder),const Size(160,100));
        final picture=recorder.endRecording();
        try{
          final image=await picture.toImage(160,100);
          try{return await bytes(image);}finally{image.dispose();}
        }finally{picture.dispose();}
      }
      try{
        for(final kind in [FMLiquidScene.white,FMLiquidScene.black,FMLiquidScene.typeLarge,
            FMLiquidScene.typeSmall,FMLiquidScene.checker,FMLiquidScene.vivid,FMLiquidScene.artwork]){
          final scene=await fmLiquidComparisonScene(kind);
          try{
            final a=await render(scene,2,1);
            final b=await render(scene,3,1);
            expect(a.take(4),orderedEquals(b.take(4)),reason:kind.name);
            expect(a[3],255);
            expect(b[3],255);
            if(kind==FMLiquidScene.white||kind==FMLiquidScene.black){
              expect(a.take(3),everyElement(closeTo(kind==FMLiquidScene.white?255:0,2)));
            }
            if(kind==FMLiquidScene.checker){
              expect(a,isNot(equals(await render(scene,2,0))));
              expect(b,isNot(equals(await render(scene,3,0))));
            }
          }finally{scene.dispose();}
        }
      }finally{c.dispose();c2.dispose();}
    });
  });
}
