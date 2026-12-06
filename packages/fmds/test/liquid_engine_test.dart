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
}
