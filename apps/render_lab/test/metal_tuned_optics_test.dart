import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/preview/metal_preview.dart';
import 'metal_optics_test.dart' show pixels;
double interiorMean(List<int> data){
  var sum=0.0;var count=0;
  for(var y=35;y<65;y++){for(var x=65;x<95;x++){
    final i=(y*160+x)*4;
    sum+=(data[i]+data[i+1]+data[i+2])/3;count++;
  }}
  return sum/count;
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('F01 finishes, exposure, reflection and opacity',() async{
    final program=await ui.FragmentProgram.fromAsset('shaders/metal_e01_f01.frag');
    final s=program.fragmentShader();
    addTearDown(s.dispose);
    for(final shape in [0.0,1.0]){
      for(final preset in FMMetalPreset.values){
        Future<List<int>> paint(FMMetalFinish finish,double rough,{double exposure=.6,double background=0,double anis=.8,double angle=0,double reflection=1})=>
          pixels(FMMetalTunedPainter(s,preset:preset,finish:finish,roughness:rough,
            shape:shape,exposure:exposure,background:background,anisotropy:anis,
            angle:angle,reflection:reflection));
        final polished=await paint(FMMetalFinish.polished,.08);
        final brushed=await paint(FMMetalFinish.brushed,.26);
        final satin=await paint(FMMetalFinish.satin,.78);
        expect(brushed,isNot(orderedEquals(polished)));
        expect(satin,isNot(orderedEquals(polished)));
        expect(satin,isNot(orderedEquals(brushed)));
        expect(await paint(FMMetalFinish.brushed,.08,anis:0),orderedEquals(polished));
        expect(await paint(FMMetalFinish.brushed,.26,angle:1.2),isNot(orderedEquals(brushed)));
        expect(interiorMean(await paint(FMMetalFinish.polished,.08,exposure:2)),
          greaterThan(interiorMean(await paint(FMMetalFinish.polished,.08,exposure:-1))));
        expect(interiorMean(await paint(FMMetalFinish.satin,.78,reflection:0)),0);
        final white=await paint(FMMetalFinish.satin,.78,background:1);
        final center=(50*160+80)*4;
        expect(white.sublist(center,center+4),orderedEquals(satin.sublist(center,center+4)));
        expect(List.generate(160*100,(i)=>satin[i*4+3]),everyElement(255));
        expect(await paint(FMMetalFinish.polished,.08),orderedEquals(polished));
      }
    }
  });
}
