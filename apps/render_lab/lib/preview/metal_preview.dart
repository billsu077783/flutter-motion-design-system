import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'preview_shell.dart';

enum FMMetalPreset {
  chrome('Chrome',(.92,.92,.93)),
  titanium('Titanium',(.60,.57,.53)),
  gold('Gold',(.98,.76,.34));
  const FMMetalPreset(this.label,this.reflectance);
  final String label;
  final (double,double,double) reflectance;
}

class FMMetalPainter extends CustomPainter {
  const FMMetalPainter(this.shader,{required this.preset,
    required this.brushed,this.roughness=.24,this.grain=.75,
    this.angle=0,this.lightRotation=0,this.shape=0,this.background=0});
  final ui.FragmentShader shader;
  final FMMetalPreset preset;
  final bool brushed;
  final double roughness,grain,angle,lightRotation,shape,background;
  @override
  void paint(Canvas canvas,Size size){
    if(size.isEmpty||!size.isFinite)return;
    final c=preset.reflectance;
    final values=<double>[size.width,size.height,c.$1,c.$2,c.$3,
      roughness,brushed?1:0,grain,angle,lightRotation,shape,background];
    for(var i=0;i<values.length;i++){shader.setFloat(i,values[i]);}
    canvas.drawRect(Offset.zero&size,Paint()..shader=shader);
  }
  @override
  bool shouldRepaint(covariant FMMetalPainter old)=>true;
}

class FMMetalPreview extends StatefulWidget {
  const FMMetalPreview({super.key});
  @override
  State<FMMetalPreview> createState()=>_FMMetalPreviewState();
}
class _FMMetalPreviewState extends State<FMMetalPreview> {
  ui.FragmentShader? polished,brushed;
  String? error;
  FMMetalPreset preset=FMMetalPreset.chrome;
  double roughness=.24,grain=.75,angle=0,lightRotation=0,shape=0,background=0;
  @override
  void initState(){super.initState();load();}
  Future<void> load() async{
    ui.FragmentShader? a,b;
    try{
      final program=await ui.FragmentProgram.fromAsset('shaders/metal_e01.frag');
      if(!mounted)return;
      a=program.fragmentShader();b=program.fragmentShader();
      setState((){polished=a;brushed=b;});
      a=null;b=null;
    }catch(e){if(mounted)setState(()=>error=e.toString());}
    finally{a?.dispose();b?.dispose();}
  }
  @override
  void dispose(){polished?.dispose();brushed?.dispose();super.dispose();}
  Widget tile(String label,ui.FragmentShader shader,bool directional)=>Column(
    crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(label),const SizedBox(height:8),
      AspectRatio(aspectRatio:1.6,child:CustomPaint(
        painter:FMMetalPainter(shader,preset:preset,brushed:directional,
          roughness:roughness,grain:grain,angle:angle,lightRotation:lightRotation,
          shape:shape,background:background))),
      const SizedBox(height:16),
    ]);
  Widget slider(String label,double value,double min,double max,ValueChanged<double> changed)=>Column(
    crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('$label / ${value.toStringAsFixed(2)}'),
      Slider(value:value,min:min,max:max,onChanged:(v)=>setState(()=>changed(v))),
    ]);
  @override
  Widget build(BuildContext context)=>FMPreviewShell(
    section:'01 / MATERIAL ENGINE',title:'Metal',
    subtitle:'E01 / LIVE CONDUCTOR OPTICS COMPARISON',
    back:OutlinedButton(onPressed:()=>Navigator.of(context).maybePop(),child:const Text('< INDEX')),
    children:[
      const Text('Opaque metal / shared geometry and studio lighting'),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:[
        for(final p in FMMetalPreset.values)ChoiceChip(label:Text(p.label),
          selected:preset==p,onSelected:(_)=>setState(()=>preset=p)),
        for(var i=0;i<2;i++)ChoiceChip(label:Text(['Sphere','Rounded bar'][i]),
          selected:shape==i,onSelected:(_)=>setState(()=>shape=i.toDouble())),
      ]),
      Wrap(spacing:8,runSpacing:8,children:[
        for(var i=0;i<4;i++)ChoiceChip(label:Text(['Studio','White','Black','Vivid'][i]),
          selected:background==i,onSelected:(_)=>setState(()=>background=i.toDouble())),
      ]),
      const SizedBox(height:16),
      if(error!=null)Text(error!)else if(polished==null||brushed==null)
        const LinearProgressIndicator()else...[
        tile('A / Isotropic polished metal',polished!,false),
        tile('B / Directional brushed metal',brushed!,true),
      ],
      slider('Roughness',roughness,.04,.85,(v)=>roughness=v),
      slider('Brushing intensity',grain,0,1,(v)=>grain=v),
      slider('Brush direction',angle,-math.pi,math.pi,(v)=>angle=v),
      slider('Studio rotation',lightRotation,-math.pi,math.pi,(v)=>lightRotation=v),
      OutlinedButton(onPressed:()=>setState((){
        preset=FMMetalPreset.chrome;roughness=.24;grain=.75;
        angle=0;lightRotation=0;shape=0;background=0;
      }),child:const Text('Reset')),
      const Text('Real Flutter fragment shader. Procedural studio reflection; no live environment map, measured alloy constants, or component runtime yet.'),
    ]);
}
