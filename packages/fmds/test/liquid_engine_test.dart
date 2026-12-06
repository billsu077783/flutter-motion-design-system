import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';

Future<ui.Image> scene() async {
  final r=ui.PictureRecorder();
  final c=Canvas(r);
  c.drawColor(const Color(0xfff5bd27),BlendMode.src);
  c.drawRect(const Rect.fromLTWH(80,0,80,100),Paint()..color=const Color(0xff1468dd));
  final p=r.endRecording();
  try{return await p.toImage(160,100);}finally{p.dispose();}
}
Future<List<int>> render(void Function(Canvas,Size) draw) async {
  final r=ui.PictureRecorder();
  draw(Canvas(r),const Size(160,100));
  final p=r.endRecording();
  try{
    final image=await p.toImage(160,100);
    try{
      final data=(await image.toByteData())!;
      return data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes).toList();
    }finally{image.dispose();}
  }finally{p.dispose();}
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('material and geometry validate finite ranges',(){
    expect(()=>FMLiquidMaterial(ior:double.nan),throwsArgumentError);
    expect(()=>FMLiquidMaterial(bodyDepth:2),throwsArgumentError);
    expect(()=>FMLiquidGeometry(radius:0),throwsArgumentError);
    expect(FMLiquidMaterial.water.bodyDepth,.65);
    expect(FMLiquidMaterial.gel.height,.24);
    expect(FMLiquidMaterial.amber.absorption.$3,2.6);
  });
  test('engine lifecycle and independent renderer resources',() async {
    final e=FMLiquidEngine(shaderAsset:'shaders/liquid_c2.frag');
    expect(()=>e.createRenderer(FMComponentKind.button),throwsStateError);
    await Future.wait([e.initialize(),e.initialize()]);
    expect(()=>e.createRenderer(FMComponentKind.card),throwsStateError);
    final a=e.createRenderer(FMComponentKind.button)..attach();
    final b=e.createRenderer(FMComponentKind.button)..attach();
    final image=await scene();
    a.setScene(image);b.setScene(image);image.dispose();
    final first=await render(a.paint);
    expect(first[3],255);
    expect(await render(b.paint),orderedEquals(first));
    a.dispose();a.dispose();
    expect(await render(b.paint),orderedEquals(first));
    b.configure(material:FMLiquidMaterial.amber,geometry:FMLiquidGeometry.reference);
    expect(await render(b.paint),isNot(orderedEquals(first)));
    b.detach();
    expect(b.hasScene,isFalse);
    expect((await render(b.paint)).every((v)=>v==0),isTrue);
    b.dispose();e.dispose();
    await expectLater(e.initialize(),throwsStateError);
  });
  test('runtime drives renderer and preserves input state',() async {
    final e=FMLiquidEngine(shaderAsset:'shaders/liquid_c2.frag');
    await e.initialize();
    final image=await scene();
    late FMLiquidRenderer renderer;
    final runtime=FMComponentRuntime(kind:FMComponentKind.button,engine:e,
      configureRenderer:(r){renderer=r as FMLiquidRenderer;renderer.setScene(image);});
    try{
      const state=FMComponentState(pressed:true,enabled:false);
      const parameters=FMParameters(reducedMotion:true);
      runtime.update(state,parameters);
      expect(renderer.state,same(state));
      expect(renderer.parameters,same(parameters));
      expect(runtime.needsFrame,isFalse);
      expect((await render(runtime.paint))[3],255);
    }finally{runtime.dispose();image.dispose();e.dispose();}
  });
  test('component alpha surface, fallback and quality round trip',() async{
    final e=FMLiquidEngine(mode:FMLiquidRenderMode.component,
      shaderAsset:'shaders/liquid_component.frag');
    addTearDown(e.dispose);
    await e.initialize();
    final r=e.createRenderer(FMComponentKind.button)..attach();
    addTearDown(r.dispose);
    final card=e.createRenderer(FMComponentKind.card)..attach();
    addTearDown(card.dispose);
    final image=await scene();
    addTearDown(image.dispose);
    final fallback=await render(r.paint);
    expect(r.fallbackReason,'scene unavailable');
    expect(fallback[3],0);
    expect(fallback[(50*160+80)*4+3],greaterThan(100));
    r.setScene(image);
    final high=await render(r.paint);
    expect(r.fallbackReason,isNull);
    expect(high[3],0);
    expect(high[(50*160+80)*4+3],255);
    expect(high,isNot(orderedEquals(fallback)));
    r.update(const FMComponentState(),const FMParameters(quality:FMQuality.low));
    expect(r.fallbackReason,'low quality');
    expect(await render(r.paint),orderedEquals(fallback));
    r.update(const FMComponentState(),const FMParameters());
    expect(await render(r.paint),orderedEquals(high));
    r.clearScene();
    expect(await render(r.paint),orderedEquals(fallback));
  });
  test('component shader failure has explicit fallback and strict mode',() async{
    final e=FMLiquidEngine(mode:FMLiquidRenderMode.component,
      shaderAsset:'shaders/nonexistent.frag',allowShaderFallback:true);
    addTearDown(e.dispose);
    await e.initialize();
    final r=e.createRenderer(FMComponentKind.button)..attach();
    addTearDown(r.dispose);
    expect(r.fallbackReason,'shader unavailable');
    expect((await render(r.paint))[(50*160+80)*4+3],greaterThan(100));
    final strict=FMLiquidEngine(mode:FMLiquidRenderMode.component,
      shaderAsset:'shaders/nonexistent.frag');
    addTearDown(strict.dispose);
    await expectLater(strict.initialize(),throwsA(anything));
  });
  test('engine switch preserves runtime state and resource ownership',() async{
    final liquid=FMLiquidEngine(mode:FMLiquidRenderMode.component,
      shaderAsset:'shaders/liquid_component.frag');
    final glass=FMGlassEngine(shaderAsset:'shaders/component_glass.frag');
    addTearDown(liquid.dispose);addTearDown(glass.dispose);
    await liquid.initialize();await glass.initialize();
    final image=await scene();
    addTearDown(image.dispose);
    late FMLiquidRenderer latest;
    final runtime=FMComponentRuntime(kind:FMComponentKind.button,engine:liquid,
      configureRenderer:(renderer){
        if(renderer is FMLiquidRenderer){latest=renderer;renderer.setScene(image);}
        if(renderer is FMGlassRenderer){renderer.setScene(image,image,image);}
      });
    addTearDown(runtime.dispose);
    const state=FMComponentState(enabled:false,selected:true);
    const parameters=FMParameters(reducedMotion:true);
    runtime.update(state,parameters);
    final first=await render(runtime.paint);
    runtime.replaceEngine(glass);
    expect(runtime.engine,same(glass));
    runtime.replaceEngine(liquid);
    expect(latest.state,same(state));expect(latest.parameters,same(parameters));
    expect(await render(runtime.paint),orderedEquals(first));
  });

  test('curved component changes body pixels without changing silhouette or material',() async{
    final e=FMLiquidEngine(mode:FMLiquidRenderMode.component,
      shaderAsset:'shaders/liquid_component.frag');
    addTearDown(e.dispose);
    await e.initialize();
    final r=e.createRenderer(FMComponentKind.button)..attach();
    addTearDown(r.dispose);
    final recorder=ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xff91a6bd),BlendMode.src);
    final picture=recorder.endRecording();
    final image=await picture.toImage(160,100);
    picture.dispose();
    addTearDown(image.dispose);
    r.setScene(image);
    final legacy=FMLiquidComponentGeometry(legacyFlat:true);
    const curved=FMLiquidComponentGeometry.standard;
    for(final material in [FMLiquidMaterial.water,FMLiquidMaterial.gel,FMLiquidMaterial.amber]){
      r.configureComponent(material:material,geometry:legacy);
      final old=await render(r.paint);
      r.configureComponent(material:material,geometry:curved);
      final next=await render(r.paint);
      expect(r.material,same(material));
      var interiorChanged=0;
      for(var y=0;y<100;y++){
        for(var x=0;x<160;x++){
          final i=(y*160+x)*4;
          expect(next[i+3],old[i+3],reason:'silhouette at $x,$y');
          if(x>=24&&x<136&&y>=24&&y<76&&
            ((next[i]-old[i]).abs()+(next[i+1]-old[i+1]).abs()+
              (next[i+2]-old[i+2]).abs()>6))interiorChanged++;
        }
      }
      expect(interiorChanged,greaterThan(50),reason:'body response beyond rim');
      expect(await render(r.paint),orderedEquals(next));
      r.configureComponent(material:material,geometry:legacy);
      expect(await render(r.paint),orderedEquals(old));
    }
  });

}
