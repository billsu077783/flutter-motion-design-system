import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'engine.dart';
import 'liquid_material.dart';

/// E03-01: static C2 viewport compositor behind the standard engine contract.
/// Button is the first trial kind; production component-local shape, capture,
/// interaction and quality policy follow in later E03/E04 slices.
class FMLiquidEngine implements FMEngine {
  FMLiquidEngine({this.shaderAsset='packages/fmds/shaders/liquid_c2.frag'});
  final String shaderAsset;
  ui.FragmentProgram? _program;
  Future<void>? _loading;
  bool _disposed=false;
  @override
  final manifest=FMEngineManifest(id:'liquid',version:'0.1.0',
    components:{FMComponentKind.button});
  @override
  Future<void> initialize() async {
    if(_disposed)throw StateError('Liquid engine disposed');
    if(_program!=null)return;
    final pending=_loading;
    if(pending!=null)return pending;
    final load=_load();
    _loading=load;
    try{await load;}finally{_loading=null;}
  }
  Future<void> _load() async {
    final program=await ui.FragmentProgram.fromAsset(shaderAsset);
    if(_disposed)throw StateError('Liquid engine disposed during initialization');
    _program=program;
  }
  @override
  FMLiquidRenderer createRenderer(FMComponentKind kind){
    final program=_program;
    if(_disposed||program==null||!manifest.components.contains(kind)){
      throw StateError('Liquid engine unavailable for $kind');
    }
    return FMLiquidRenderer._(program.fragmentShader());
  }
  @override
  void dispose(){_disposed=true;_program=null;}
}

/// Owns its shader and a cloned, host-aligned opaque scene image.
/// Paint covers the entire supplied viewport, including the background.
/// Not yet a transparent overlay over arbitrary component content.
class FMLiquidRenderer implements FMComponentRenderer {
  FMLiquidRenderer._(this._shader);
  final ui.FragmentShader _shader;
  ui.Image? _scene;
  bool _attached=false,_disposed=false;
  FMLiquidMaterial _material=FMLiquidMaterial.water;
  FMLiquidGeometry _geometry=FMLiquidGeometry.reference;
  FMComponentState _state=const FMComponentState();
  FMParameters _parameters=const FMParameters();
  FMComponentState get state=>_state;
  FMParameters get parameters=>_parameters;
  FMLiquidMaterial get material=>_material;
  FMLiquidGeometry get geometry=>_geometry;
  bool get hasScene=>_scene!=null;
  void _check(){if(_disposed)throw StateError('Liquid renderer disposed');}
  @override
  void attach(){_check();_attached=true;}
  void setScene(ui.Image image){
    _check();
    final next=image.clone();
    final previous=_scene;
    _scene=next;
    previous?.dispose();
  }
  void configure({required FMLiquidMaterial material,required FMLiquidGeometry geometry}){
    _check();_material=material;_geometry=geometry;
  }
  @override
  Size measure(BoxConstraints constraints,Size contentSize){
    _check();return constraints.constrain(contentSize);
  }
  @override
  void update(FMComponentState state,FMParameters parameters){
    _check();_state=state;_parameters=parameters;
    // No state-driven optics or motion until E04; preserve frozen C2 pixels.
  }
  @override
  void paint(Canvas canvas,Size size){
    final scene=_scene;
    if(!_attached||_disposed||scene==null||size.isEmpty||!size.isFinite)return;
    final m=_material,g=_geometry;
    final values=<double>[size.width,size.height,g.distance,g.blend,g.radius,
      m.height,m.ior,m.roughness,m.refraction,m.specular,
      m.absorption.$1,m.absorption.$2,m.absorption.$3,3,g.organic?1:0,
      m.bodyDepth,m.softHighlight,m.internalBend];
    for(var i=0;i<values.length;i++){_shader.setFloat(i,values[i]);}
    _shader.setImageSampler(0,scene);
    canvas.drawRect(Offset.zero&size,Paint()..shader=_shader);
  }
  @override
  void detach(){
    _attached=false;_scene?.dispose();_scene=null;
  }
  @override
  void dispose(){
    if(_disposed)return;
    detach();_disposed=true;_shader.dispose();
  }
}
