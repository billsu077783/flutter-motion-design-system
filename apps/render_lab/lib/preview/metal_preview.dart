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


enum FMMetalFinish { polished, brushed, satin }
class FMMetalTunedPainter extends CustomPainter {
  const FMMetalTunedPainter(this.shader,{required this.preset,required this.finish,
    this.roughness=.08,this.anisotropy=.8,this.grain=.85,this.angle=0,
    this.lightRotation=0,this.shape=0,this.background=0,this.exposure=.6,
    this.reflection=1,this.keyLight=1,this.fillLight=1,this.ambient=1,
    this.contrast=1,this.lightSize=1});
  final ui.FragmentShader shader;
  final FMMetalPreset preset;
  final FMMetalFinish finish;
  final double roughness,anisotropy,grain,angle,lightRotation,shape,background,
    exposure,reflection,keyLight,fillLight,ambient,contrast,lightSize;
  @override
  void paint(Canvas canvas,Size size){
    if(size.isEmpty||!size.isFinite)return;
    final c=preset.reflectance;
    final values=<double>[size.width,size.height,c.$1,c.$2,c.$3,
      roughness,finish==FMMetalFinish.brushed?anisotropy:0,grain,angle,
      lightRotation,shape,background,exposure,reflection,keyLight,fillLight,
      ambient,contrast,lightSize];
    for(var i=0;i<values.length;i++){shader.setFloat(i,values[i]);}
    canvas.drawRect(Offset.zero&size,Paint()..shader=shader);
  }
  @override
  bool shouldRepaint(covariant FMMetalTunedPainter old)=>true;
}

class FMMetalPreview extends StatefulWidget {
  const FMMetalPreview({super.key});
  @override
  State<FMMetalPreview> createState()=>_FMMetalPreviewState();
}
class _FMMetalPreviewState extends State<FMMetalPreview> {
  final shaders=<ui.FragmentShader>[];
  String? error;
  FMMetalPreset preset=FMMetalPreset.chrome;
  final roughness=[.08,.26,.78];
  int focus=0;
  bool compare=true,reference=false;
  double grain=.85,anisotropy=.8,angle=0,lightRotation=0,shape=0,background=0,
    exposure=.6,reflection=1,keyLight=1,fillLight=1,ambient=1,contrast=1,lightSize=1;
  @override
  void initState(){super.initState();load();}
  Future<void> load() async{
    final pending=<ui.FragmentShader>[];
    try{
      final original=await ui.FragmentProgram.fromAsset('shaders/metal_e01.frag');
      final tuned=await ui.FragmentProgram.fromAsset('shaders/metal_e01_f01.frag');
      if(!mounted)return;
      for(var i=0;i<2;i++){pending.add(original.fragmentShader());}
      for(var i=0;i<3;i++){pending.add(tuned.fragmentShader());}
      setState(()=>shaders.addAll(pending));
      pending.clear();
    }catch(e){if(mounted)setState(()=>error=e.toString());}
    finally{for(final s in pending){s.dispose();}}
  }
  @override
  void dispose(){for(final s in shaders){s.dispose();}super.dispose();}
  Widget tile(String label,CustomPainter painter)=>Column(
    crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(label),const SizedBox(height:8),
      AspectRatio(aspectRatio:1.6,child:CustomPaint(painter:painter)),
      const SizedBox(height:16),
    ]);
  CustomPainter tuned(int i)=>FMMetalTunedPainter(shaders[i+2],preset:preset,
    finish:FMMetalFinish.values[i],roughness:roughness[i],anisotropy:anisotropy,
    grain:grain,angle:angle,lightRotation:lightRotation,shape:shape,
    background:background,exposure:exposure,reflection:reflection,keyLight:keyLight,
    fillLight:fillLight,ambient:ambient,contrast:contrast,lightSize:lightSize);
  Widget slider(String label,double value,double min,double max,ValueChanged<double> changed)=>Column(
    crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('$label / ${value.toStringAsFixed(2)}'),
      Slider(value:value,min:min,max:max,onChanged:(v)=>setState(()=>changed(v))),
    ]);
  void reset(){setState((){
    roughness.setAll(0,[.08,.26,.78]);grain=.85;anisotropy=.8;angle=0;
    lightRotation=0;exposure=.6;reflection=1;keyLight=1;fillLight=1;
    ambient=1;contrast=1;lightSize=1;
  });}
  @override
  Widget build(BuildContext context)=>FMPreviewShell(
    section:'01 / MATERIAL ENGINE',title:'Metal',
    subtitle:'E01-F01 / POLISHED · BRUSHED · SATIN',
    back:OutlinedButton(onPressed:()=>Navigator.of(context).maybePop(),child:const Text('< INDEX')),
    children:[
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
      Wrap(spacing:8,runSpacing:8,children:[
        for(var i=0;i<3;i++)ChoiceChip(label:Text(['Polished','Brushed','Satin matte'][i]),
          selected:focus==i,onSelected:(_)=>setState(()=>focus=i)),
        FilterChip(label:const Text('Compare all'),selected:compare,
          onSelected:(v)=>setState(()=>compare=v)),
        FilterChip(label:const Text('Original E01 A/B'),selected:reference,
          onSelected:(v)=>setState(()=>reference=v)),
      ]),
      const SizedBox(height:12),
      if(error!=null)Text(error!)else if(shaders.length!=5)
        const LinearProgressIndicator()else...[
        tile(['A / Polished F01','B / Brushed F01','C / Satin matte F01'][focus],tuned(focus)),
      ],
      slider('Exposure / EV',exposure,-2,3,(v)=>exposure=v),
      slider('Reflection strength',reflection,0,2,(v)=>reflection=v),
      slider('Surface roughness / selected finish',roughness[focus],.025,.96,(v)=>roughness[focus]=v),
      Wrap(spacing:8,children:[
        OutlinedButton(onPressed:reset,child:const Text('Reset optics')),
        OutlinedButton(onPressed:()=>setState((){
          focus=0;exposure=1.25;keyLight=1.5;contrast=1.15;roughness[0]=.04;
        }),child:const Text('Bright mirror')),
        OutlinedButton(onPressed:()=>setState((){
          focus=2;roughness[2]=.88;exposure=.4;keyLight=.8;ambient=1.2;
        }),child:const Text('Soft matte')),
      ]),
      ExpansionTile(title:const Text('Advanced optical controls'),children:[
        slider('Key light',keyLight,0,3,(v)=>keyLight=v),
        slider('Fill light',fillLight,0,3,(v)=>fillLight=v),
        slider('Ambient reflection',ambient,0,2,(v)=>ambient=v),
        slider('Contrast',contrast,.5,2,(v)=>contrast=v),
        slider('Light panel size',lightSize,.35,1.8,(v)=>lightSize=v),
        slider('Brushed anisotropy',anisotropy,0,1,(v)=>anisotropy=v),
        slider('Brushing intensity',grain,0,1,(v)=>grain=v),
        slider('Brush direction',angle,-math.pi,math.pi,(v)=>angle=v),
        slider('Studio rotation',lightRotation,-math.pi,math.pi,(v)=>lightRotation=v),
      ]),
      if(shaders.length==5&&compare)
        for(var i=0;i<3;i++)if(i!=focus)
          tile(['A / Polished F01','B / Brushed F01','C / Satin matte F01'][i],tuned(i)),
      if(shaders.length==5&&reference)...[
        const Text('Original E01 / original optical defaults; shared metal, geometry and backdrop'),
        for(var i=0;i<2;i++)tile(['Original A / Polished','Original B / Brushed'][i],
          FMMetalPainter(shaders[i],preset:preset,brushed:i==1,shape:shape,background:background)),
      ],
      Text('Optics: EV ${exposure.toStringAsFixed(2)} / reflection ${reflection.toStringAsFixed(2)} / roughness ${roughness.map((r)=>r.toStringAsFixed(2)).join(" / ")}'),
      const Text('Procedural studio; bounded angular filtering, not calibrated BRDF. Satin is opaque conductor reflection. No component runtime yet.'),
    ]);
}
