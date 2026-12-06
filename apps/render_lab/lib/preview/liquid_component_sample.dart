import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:fmds/fmds.dart';

/// Live component on an isolated background. Captured region matches its
/// logical bounds; foreground content is never part of the capture.
class FMLiquidComponentSample extends StatefulWidget {
  const FMLiquidComponentSample({super.key,required this.scene,required this.material});
  final ui.Image scene;
  final FMLiquidMaterial material;
  @override
  State<FMLiquidComponentSample> createState()=>_FMLiquidComponentSampleState();
}
class _FMLiquidComponentSampleState extends State<FMLiquidComponentSample>{
  final liquid=FMLiquidEngine(mode:FMLiquidRenderMode.component,allowShaderFallback:true);
  final glass=FMGlassEngine();
  final registry=FMEngineRegistry();
  final boundaryKey=GlobalKey();
  late final capture=FMBackdropCapture(boundaryKey);
  late final refresh=FMBackdropRefresh(captureScene);
  FMComponentRuntime? runtime;
  FMSceneTextures? textures;
  Size? viewport;
  Rect? region, capturedRegion;
  int generation=0,taps=0;
  bool dark=false,enabled=true,auto=true,contactShadow=false;
  FMLiquidComponentProfile profile=FMLiquidComponentProfile.curved;
  FMQuality quality=FMQuality.high;
  String engineId='liquid',activeEngine='liquid';
  String? error;
  double radius=22;
  @override
  void initState(){
    super.initState();registry.register(liquid);registry.register(glass);load();
  }
  Future<void> load() async{
    try{
      await liquid.initialize();
      if(!mounted)return;
      final next=FMComponentRuntime(kind:FMComponentKind.button,engine:liquid,
        configureRenderer:configure);
      next.addListener(onRuntimeChanged);
      setState(()=>runtime=next);
      refresh.invalidate();
    }catch(e){if(mounted)setState(()=>error=e.toString());}
  }
  void onRuntimeChanged(){
    final id=runtime?.engine.manifest.id;
    if(id==null||id==activeEngine)return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted&&runtime!=null&&activeEngine!=runtime!.engine.manifest.id){
        setState(()=>activeEngine=runtime!.engine.manifest.id);
      }
    });
  }
  void configure(FMComponentRenderer renderer){
    final current=region==capturedRegion?textures:null;
    if(renderer is FMLiquidRenderer){
      renderer.configureComponent(material:widget.material,
        geometry:FMLiquidComponentGeometry(cornerRadius:radius,profile:profile),dark:dark);
      if(current!=null){renderer.setScene(current.scene);}else{renderer.clearScene();}
    }else if(renderer is FMGlassRenderer){
      final size=region?.size;
      if(size!=null&&!size.isEmpty){
        renderer.geometry=FMGlassGeometry.fromLayout(size,size,radius);
      }
      if(current!=null){renderer.setScene(current.scene,current.soft,current.environment,dark:dark);}
      else{renderer.detach();renderer.attach();}
    }
  }
  void invalidate(){
    generation++;
    if(auto)refresh.invalidate();
  }
  @override
  void didUpdateWidget(covariant FMLiquidComponentSample oldWidget){
    super.didUpdateWidget(oldWidget);
    if(!identical(oldWidget.scene,widget.scene)){invalidate();}
    if(runtime!=null)runtime!.configure(configure);
  }
  Future<void> captureScene() async{
    final rect=region, current=runtime;
    if(rect==null||current==null||!mounted)return;
    final token=++generation;
    FMSceneTextures? next;
    try{
      next=await capture.capture(environment:widget.scene,sigma:0,region:rect);
      if(!mounted||token!=generation||next==null)return;
      final previous=textures,previousRegion=capturedRegion;
      textures=next;capturedRegion=rect;
      try{current.refreshResources();}catch(_){textures=previous;capturedRegion=previousRegion;rethrow;}
      next=null;
      previous?.dispose();
      setState(()=>error=null);
    }catch(e){if(mounted&&token==generation)setState(()=>error=e.toString());}
    finally{next?.dispose();}
  }
  @override
  void dispose(){
    generation++;refresh.dispose();capture.dispose();runtime?.removeListener(onRuntimeChanged);runtime?.dispose();
    textures?.dispose();liquid.dispose();glass.dispose();super.dispose();
  }
  @override
  Widget build(BuildContext context){
    final current=runtime;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('E03-F03 / F01 baseline + radial dome experiment'),
      const SizedBox(height:8),
      if(error!=null)Text(error!),
      if(current==null)const LinearProgressIndicator()
      else AspectRatio(aspectRatio:1.6,child:LayoutBuilder(builder:(context,c){
        final size=c.biggest;
        final bounds=Rect.fromCenter(center:size.center(Offset.zero),
          width:size.width*.64,height:size.height*.32);
        if(viewport!=size){
          viewport=size;region=bounds;invalidate();
          WidgetsBinding.instance.addPostFrameCallback((_){
            if(mounted&&region==bounds&&capturedRegion!=bounds)current.refreshResources();
          });
        }
        return Stack(fit:StackFit.expand,children:[
          RepaintBoundary(key:boundaryKey,child:RawImage(image:widget.scene,fit:BoxFit.fill)),
          if(contactShadow&&activeEngine=='liquid'&&quality!=FMQuality.low)
            Positioned.fromRect(rect:bounds,child:IgnorePointer(child:DecoratedBox(
              decoration:BoxDecoration(
                borderRadius:BorderRadius.circular(radius.clamp(0.0,bounds.shortestSide/2).toDouble()),
                boxShadow:const [BoxShadow(color:Color(0x400d2034),blurRadius:9,offset:Offset(1,4))],
              ),
            ))),
          Positioned.fromRect(rect:bounds,child:FMEngineBinding(runtime:current,registry:registry,
            appDefault:'liquid',engineId:engineId,
            onError:(e,_)=>setState(()=>error=e.toString()),
            child:FMButton(runtime:current,
              parameters:FMParameters(quality:quality,reducedMotion:true),
              onPressed:enabled?()=>setState(()=>taps++):null,
              child:Center(child:Text('Activate · $taps',style:const TextStyle(
                color:Colors.white,fontWeight:FontWeight.bold,
                shadows:[Shadow(color:Colors.black,blurRadius:4)])))))),
        ]);
      })),
      Wrap(spacing:8,runSpacing:8,children:[
        for(final id in ['liquid','glass'])ChoiceChip(label:Text(id),selected:engineId==id,
          onSelected:(_)=>setState(()=>engineId=id)),
        for(final q in FMQuality.values)ChoiceChip(label:Text(q.name),selected:quality==q,
          onSelected:(_)=>setState(()=>quality=q)),
        FilterChip(label:const Text('Enabled'),selected:enabled,onSelected:(v)=>setState(()=>enabled=v)),
        FilterChip(label:const Text('Auto capture'),selected:auto,onSelected:(v){setState(()=>auto=v);if(v)refresh.invalidate();}),
        OutlinedButton(onPressed:refresh.invalidate,child:const Text('Refresh capture')),
        FilterChip(label:const Text('Dark fallback'),selected:dark,onSelected:(v){
          setState(()=>dark=v);current?.configure(configure);
        }),
      ]),
      const Text('COMPONENT OPTICAL PROFILE / SAME MATERIAL'),
      Wrap(spacing:8,runSpacing:8,children:[
        for(final entry in const {
          FMLiquidComponentProfile.curved:'F01 / Default baseline',
          FMLiquidComponentProfile.radialDome:'F03 / Radial dome experiment',
          FMLiquidComponentProfile.rounded:'F02 / Rejected crown',
          FMLiquidComponentProfile.original:'Original E03',
        }.entries)
          ChoiceChip(label:Text(entry.value),selected:profile==entry.key,
            onSelected:(_){setState(()=>profile=entry.key);current?.configure(configure);}),
      ]),
      FilterChip(label:const Text('Contact shadow / lab only'),selected:contactShadow,
        onSelected:(v)=>setState(()=>contactShadow=v)),
      Text('Corner radius / ${radius.toStringAsFixed(0)}'),
      Slider(value:radius,min:0,max:60,onChanged:(v){setState(()=>radius=v);current?.configure(configure);}),
      Text('Active engine: $activeEngine / activations: $taps'),
      const Text('F01 restored as default. F03 uses one radial cap from the exact rounded rectangle; F02 retained as rejected history. Optional lab-only contact shadow is outside capture and off by default. C2 material and silhouette unchanged. High and medium share the optical profile; low/missing texture use fallback. E04 adds state motion.'),
    ]);
  }
}
