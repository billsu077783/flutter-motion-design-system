import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'preview_shell.dart';
import 'liquid_comparison_scene.dart';
import 'package:fmds/fmds.dart';
import 'liquid_runtime_sample.dart';
import 'liquid_component_sample.dart';

enum FMLiquidOpticsPreset { water, gel, amber }

class FMLiquidOpticsPainter extends CustomPainter {
  const FMLiquidOpticsPainter(this.shader,this.scene,{
    required this.route, required this.distance, required this.blend,
    required this.radius, required this.height, required this.ior,
    required this.roughness, required this.refraction, required this.specular,
    required this.absorption, required this.shape,
    this.bodyDepth=0, this.softHighlight=0, this.internalBend=0,
  });
  final ui.FragmentShader shader;
  final ui.Image scene;
  final double route,distance,blend,radius,height,ior,roughness,refraction,specular,shape;
  final (double,double,double) absorption;
  final double bodyDepth,softHighlight,internalBend;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final values=<double>[size.width,size.height,distance,blend,radius,height,ior,
      roughness,refraction,specular,absorption.$1,absorption.$2,absorption.$3,route,shape];
    for (var i=0;i<values.length;i++) { shader.setFloat(i,values[i]); }
    if(route==3){
      shader.setFloat(15,bodyDepth);
      shader.setFloat(16,softHighlight);
      shader.setFloat(17,internalBend);
    }
    shader.setImageSampler(0,scene);
    canvas.drawRect(Offset.zero & size,Paint()..shader=shader);
  }
  @override
  bool shouldRepaint(covariant FMLiquidOpticsPainter oldDelegate)=>true;
}

/// Real sampled texture, generated locally by Canvas; no illustrative assets.
Future<ui.Image> fmLiquidOpticsScene({required bool dark, required bool grid}) async {
  const size=Size(640,400);
  final recorder=ui.PictureRecorder();
  final canvas=Canvas(recorder);
  final rect=Offset.zero & size;
  canvas.drawRect(rect,Paint()..shader=ui.Gradient.linear(
    const Offset(0,400),const Offset(640,0),
    dark ? [const Color(0xff536b8e),const Color(0xff151d2b)] :
      [const Color(0xffe3ecf8),const Color(0xff687f9e)]));
  if (grid) {
    final paint=Paint()..strokeWidth=2..color=dark?const Color(0xff849ab5):const Color(0xff435d7b);
    for(var x=0;x<640;x+=32) {
      canvas.drawLine(Offset(x.toDouble(),0),Offset(x.toDouble(),400),paint);
    }
    for(var y=0;y<400;y+=32) {
      canvas.drawLine(Offset(0,y.toDouble()),Offset(640,y.toDouble()),paint);
    }
    canvas.drawCircle(const Offset(210,180),45,Paint()..color=const Color(0xffe9b36d));
    canvas.drawCircle(const Offset(440,235),38,Paint()..color=const Color(0xff5bd0b5));
  }
  final picture=recorder.endRecording();
  try {return await picture.toImage(640,400);} finally {picture.dispose();}
}

class FMLiquidOpticsPreview extends StatefulWidget {
  const FMLiquidOpticsPreview({super.key});
  @override
  State<FMLiquidOpticsPreview> createState()=>_FMLiquidOpticsPreviewState();
}
class _FMLiquidOpticsPreviewState extends State<FMLiquidOpticsPreview> {
  ui.FragmentShader? a,b,c,tuned;
  bool showB=false;
  bool showRuntime=true;
  double bodyDepth=.65,softHighlight=.65,internalBend=.70;
  bool showA=false;
  final scenes=<FMLiquidScene,ui.Image>{};
  FMLiquidScene selectedScene=FMLiquidScene.studio;
  String? error;
  bool organic=true;
  double distance=.43,blend=.13,radius=.20,height=.12,ior=1.333,roughness=.08,
    refraction=1,specular=1;
  (double,double,double) absorption=(.025,.012,.006);
  FMLiquidOpticsPreset preset=FMLiquidOpticsPreset.water;
  @override
  void initState(){super.initState();load();}
  Future<void> load() async {
    final images=<FMLiquidScene,ui.Image>{};
    ui.FragmentShader? first,second,third,fourth;
    try {
      final program=await ui.FragmentProgram.fromAsset('shaders/liquid_optics.frag');
      final opticsC=await ui.FragmentProgram.fromAsset('shaders/liquid_optics_c.frag');
      final opticsC2=await ui.FragmentProgram.fromAsset('shaders/liquid_optics_c2.frag');
      for(final scene in FMLiquidScene.values){
        if(!mounted)return;
        images[scene]=scene.index<FMLiquidScene.white.index
          ? await fmLiquidOpticsScene(
              dark:scene==FMLiquidScene.darkStudio||scene==FMLiquidScene.darkGrid,
              grid:scene==FMLiquidScene.grid||scene==FMLiquidScene.darkGrid)
          : await fmLiquidComparisonScene(scene);
      }
      if(!mounted)return;
      first=program.fragmentShader(); second=program.fragmentShader(); third=opticsC.fragmentShader();fourth=opticsC2.fragmentShader();
      setState((){a=first;b=second;c=third;tuned=fourth;scenes.addAll(images);});
      images.clear(); first=null;second=null;third=null;fourth=null;
    } catch(e){if(mounted)setState(()=>error=e.toString());}
    finally {first?.dispose();second?.dispose();third?.dispose();fourth?.dispose();for(final image in images.values){image.dispose();}}
  }
  @override
  void dispose(){a?.dispose();b?.dispose();c?.dispose();tuned?.dispose();for(final image in scenes.values){image.dispose();}super.dispose();}
  void selectPreset(FMLiquidOpticsPreset value) {
    setState((){
      preset=value;
      switch(value){
        case FMLiquidOpticsPreset.water:
          height=.12;ior=1.333;roughness=.08;absorption=(.025,.012,.006);
          break;
        case FMLiquidOpticsPreset.gel:
          height=.24;ior=1.42;roughness=.12;absorption=(1.65,.40,.045);
          break;
        case FMLiquidOpticsPreset.amber:
          height=.19;ior=1.46;roughness=.05;absorption=(.035,.55,2.6);
          break;
      }
      refraction=1;specular=1;
    });
  }
  Widget slider(String label,double value,double min,double max,ValueChanged<double> change)=>
    Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('$label / ${value.toStringAsFixed(2)}'),
      Slider(value:value,min:min,max:max,onChanged:change),
    ]);
  Widget sample(String title,ui.FragmentShader shader,double route)=>Column(
    crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title),const SizedBox(height:8),
      AspectRatio(aspectRatio:1.6,child:CustomPaint(painter:FMLiquidOpticsPainter(
        shader,scenes[selectedScene]!,route:route,distance:distance,blend:blend,
        radius:radius,height:height,ior:ior,roughness:roughness,refraction:refraction,
        specular:specular,absorption:absorption,shape:organic?1:0,
        bodyDepth:bodyDepth,softHighlight:softHighlight,internalBend:internalBend))),
    ]);
  @override
  Widget build(BuildContext context)=>FMPreviewShell(
    section:'01 / MATERIAL ENGINE',title:'Liquid Optics',
    subtitle:'D06-E03 / ENGINE INTEGRATION',
    back:TextButton(onPressed:()=>Navigator.of(context).pop(),child:const Text('< BACK')),
    children:[
      const Text('BACKGROUND / SAME SCENE FOR ALL ROUTES'),
      const SizedBox(height:8),
      Wrap(spacing:8,runSpacing:8,children:[
        for(final scene in FMLiquidScene.values)
          ChoiceChip(key:ValueKey('liquid-scene-${scene.name}'),
            label:Text(scene.label),selected:selectedScene==scene,
            onSelected:(_)=>setState(()=>selectedScene=scene)),
      ]),
      const SizedBox(height:12),
      if(error!=null) Text(error!) else if(a==null||b==null||c==null||tuned==null) const LinearProgressIndicator()
      else LayoutBuilder(builder:(context,constraints){
        final first=sample('A / Height-field refraction',a!,0);
        final second=sample('B / Dual-interface approximation',b!,1);
        final third=sample('C / Accepted optical reference',c!,2);
        final fourth=sample('C2 / Body optics tuning',tuned!,3);
        final comparison=constraints.maxWidth>=680?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Expanded(child:third),const SizedBox(width:12),Expanded(child:fourth),
        ]):Column(children:[third,const SizedBox(height:16),fourth]);
        return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          comparison,
          if(showRuntime)...[
            const SizedBox(height:16),
            FMLiquidRuntimeSample(scene:scenes[selectedScene]!,
              material:FMLiquidMaterial(height:height,ior:ior,roughness:roughness,
                refraction:refraction,specular:specular,absorption:absorption,
                bodyDepth:bodyDepth,softHighlight:softHighlight,internalBend:internalBend),
              geometry:FMLiquidGeometry(distance:distance,blend:blend,radius:radius,organic:organic)),
            const SizedBox(height:16),
            FMLiquidComponentSample(scene:scenes[selectedScene]!,
              material:FMLiquidMaterial(height:height,ior:ior,roughness:roughness,
                refraction:refraction,specular:specular,absorption:absorption,
                bodyDepth:bodyDepth,softHighlight:softHighlight,internalBend:internalBend)),
          ],
          if(showB)...[const SizedBox(height:16),second],if(showA)...[const SizedBox(height:16),first],
        ]);
      }),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:[
        for(final value in FMLiquidOpticsPreset.values)
          ChoiceChip(label:Text(value.name),selected:preset==value,onSelected:(_)=>selectPreset(value)),
        FilterChip(label:const Text('Show package runtime'),selected:showRuntime,onSelected:(v)=>setState(()=>showRuntime=v)),
        FilterChip(label:const Text('Show original B'),selected:showB,onSelected:(v)=>setState(()=>showB=v)),
        FilterChip(label:const Text('Show original A'),selected:showA,onSelected:(v)=>setState(()=>showA=v)),
        FilterChip(label:const Text('Organic shape'),selected:organic,onSelected:(v)=>setState(()=>organic=v)),
        OutlinedButton(onPressed:()=>setState(()=>distance=.12),child:const Text('Merge')),
        OutlinedButton(onPressed:()=>setState((){distance=.43;blend=.13;radius=.20;organic=true;}),child:const Text('Organic reference')),
        OutlinedButton(onPressed:()=>setState((){distance=.34;blend=.17;radius=.23;organic=true;}),child:const Text('Previous geometry')),
        OutlinedButton(onPressed:()=>setState((){distance=.75;organic=false;}),child:const Text('Separate')),
        OutlinedButton(onPressed:(){selectPreset(FMLiquidOpticsPreset.water);setState((){
          distance=.43;blend=.13;radius=.20;selectedScene=FMLiquidScene.studio;organic=true;showA=false;showB=false;showRuntime=true;bodyDepth=.65;softHighlight=.65;internalBend=.70;
        });},child:const Text('Reset')),
      ]),
      const SizedBox(height:12),
      slider('Separation',distance,0,.85,(v)=>setState(()=>distance=v)),
      slider('Blend',blend,.005,.3,(v)=>setState(()=>blend=v)),
      slider('Radius',radius,.1,.25,(v)=>setState(()=>radius=v)),
      slider('Surface height',height,.025,.30,(v)=>setState(()=>height=v)),
      slider('IOR',ior,1.01,1.7,(v)=>setState(()=>ior=v)),
      slider('Roughness',roughness,.02,.65,(v)=>setState(()=>roughness=v)),
      slider('Refraction',refraction,0,2,(v)=>setState(()=>refraction=v)),
      slider('Specular / reflection',specular,0,2,(v)=>setState(()=>specular=v)),
      const SizedBox(height:12),
      const Text('C2 ONLY / BODY TUNING'),
      slider('Body optical depth',bodyDepth,0,1,(v)=>setState(()=>bodyDepth=v)),
      slider('Rounded interior highlights',softHighlight,0,1,(v)=>setState(()=>softHighlight=v)),
      slider('Internal refraction path',internalBend,0,1,(v)=>setState(()=>internalBend=v)),
      Wrap(spacing:8,children:[
        OutlinedButton(onPressed:()=>setState((){bodyDepth=0;softHighlight=0;internalBend=0;}),
          child:const Text('Neutral / match C')),
        OutlinedButton(onPressed:()=>setState((){bodyDepth=.65;softHighlight=.65;internalBend=.70;}),
          child:const Text('C2 tuned defaults')),
      ]),
      const Text('C is the accepted edge reference, unchanged. C2 adjusts interior optical depth, highlight shape and sampled refraction path only. Contact edge is protected. Neutral matches C. All backgrounds are actual sampled Canvas textures, not overlays. No physical caustics or fluid simulation.'),

    ]);
}
