import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:fmds/fmds.dart';

/// Side-by-side validation of the package runtime against the frozen C2 lab.
class FMLiquidRuntimeSample extends StatefulWidget {
  const FMLiquidRuntimeSample({super.key,required this.scene,
    required this.material,required this.geometry});
  final ui.Image scene;
  final FMLiquidMaterial material;
  final FMLiquidGeometry geometry;
  @override
  State<FMLiquidRuntimeSample> createState()=>_FMLiquidRuntimeSampleState();
}
class _FMLiquidRuntimeSampleState extends State<FMLiquidRuntimeSample>{
  final engine=FMLiquidEngine();
  FMComponentRuntime? runtime;
  String? error;
  @override
  void initState(){super.initState();load();}
  Future<void> load() async {
    try{
      await engine.initialize();
      if(!mounted)return;
      final next=FMComponentRuntime(kind:FMComponentKind.button,engine:engine,
        configureRenderer:(renderer){
          final liquid=renderer as FMLiquidRenderer;
          liquid.setScene(widget.scene);
          liquid.configure(material:widget.material,geometry:widget.geometry);
        });
      setState(()=>runtime=next);
    }catch(e){if(mounted)setState(()=>error=e.toString());}
  }
  @override
  void didUpdateWidget(covariant FMLiquidRuntimeSample oldWidget){
    super.didUpdateWidget(oldWidget);
    runtime?.configure((renderer){
      final liquid=renderer as FMLiquidRenderer;
      if(!identical(oldWidget.scene,widget.scene))liquid.setScene(widget.scene);
      liquid.configure(material:widget.material,geometry:widget.geometry);
    });
  }
  @override
  void dispose(){runtime?.dispose();engine.dispose();super.dispose();}
  @override
  Widget build(BuildContext context){
    final current=runtime;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('C2 / Package engine runtime (E03-01)'),
      const SizedBox(height:8),
      if(error!=null)Text(error!)
      else if(current==null)const LinearProgressIndicator()
      else AspectRatio(aspectRatio:1.6,child:FMComponentSurface(
        runtime:current,child:const SizedBox.expand())),
    ]);
  }
}
