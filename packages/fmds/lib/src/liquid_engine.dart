import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'engine.dart';
import 'liquid_material.dart';

enum FMLiquidRenderMode { reference, component }

/// Shared program with independent renderer ownership. Reference mode is
/// the exact frozen C2 compositor; component mode paints a local alpha surface.
class FMLiquidEngine implements FMEngine {
  FMLiquidEngine({String? shaderAsset,this.mode=FMLiquidRenderMode.reference,
    this.allowShaderFallback=false}) : shaderAsset=shaderAsset??
      (mode==FMLiquidRenderMode.reference?'packages/fmds/shaders/liquid_c2.frag':
        'packages/fmds/shaders/liquid_component.frag');
  final String shaderAsset;
  final FMLiquidRenderMode mode;
  final bool allowShaderFallback;
  Object? _shaderError;
  Object? get shaderError=>_shaderError;
  ui.FragmentProgram? _program;
  Future<void>? _loading;
  bool _disposed=false;
  @override
  late final manifest=FMEngineManifest(id:'liquid',version:'0.1.0',
    components:{FMComponentKind.button,if(mode==FMLiquidRenderMode.component)FMComponentKind.card});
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
    try{
      final program=await ui.FragmentProgram.fromAsset(shaderAsset);
      if(_disposed)throw StateError('Liquid engine disposed during initialization');
      _program=program;_shaderError=null;
    }catch(e){
      if(_disposed||!allowShaderFallback||mode==FMLiquidRenderMode.reference)rethrow;
      _shaderError=e;
    }
  }
  @override
  FMLiquidRenderer createRenderer(FMComponentKind kind){
    final program=_program;
    if(_disposed||(program==null&&_shaderError==null)||!manifest.components.contains(kind)){
      throw StateError('Liquid engine unavailable for $kind');
    }
    return FMLiquidRenderer._(program?.fragmentShader(),mode);
  }
  @override
  void dispose(){_disposed=true;_program=null;}
}

/// Owns its shader and an independently retained, host-aligned scene.
class FMLiquidRenderer implements FMComponentRenderer {
  FMLiquidRenderer._(this._shader,this.mode);
  final ui.FragmentShader? _shader;
  final FMLiquidRenderMode mode;
  ui.Image? _scene;
  bool _attached=false,_disposed=false;
  FMLiquidMaterial _material=FMLiquidMaterial.water;
  FMLiquidGeometry _geometry=FMLiquidGeometry.reference;
  FMLiquidComponentGeometry _componentGeometry=FMLiquidComponentGeometry.standard;
  bool _dark=false;
  String? get fallbackReason=>mode==FMLiquidRenderMode.reference?null:
    _parameters.quality==FMQuality.low?'low quality':_shader==null?'shader unavailable':
    _scene==null?'scene unavailable':null;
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
  void clearScene(){_check();_scene?.dispose();_scene=null;}
  void configureComponent({required FMLiquidMaterial material,
    required FMLiquidComponentGeometry geometry,bool dark=false}){
    _check();
    if(mode!=FMLiquidRenderMode.component)throw StateError('Not a component renderer');
    _material=material;_componentGeometry=geometry;_dark=dark;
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
    // State-driven motion is E04. Reference mode stays pixel-identical.
  }
  @override
  void paint(Canvas canvas,Size size){
    final scene=_scene;
    if(!_attached||_disposed||size.isEmpty||!size.isFinite)return;
    final shader=_shader;
    final local=mode==FMLiquidRenderMode.component;
    if(local&&(fallbackReason!=null||size.shortestSide<4)){
      _paintFallback(canvas,size);return;
    }
    if(shader==null||scene==null)return;
    final m=_material,g=_geometry;
    final halfWidth=(size.width/2-1)/size.height;
    final halfHeight=(size.height/2-1)/size.height;
    final corner=math.min(_componentGeometry.cornerRadius,
      math.max(0.0,size.shortestSide/2-1))/size.height;
    double intensity(double v)=>v.isFinite?v.clamp(0.0,2.0).toDouble():1;
    final refraction=local?(m.refraction*intensity(_parameters.materialIntensity)).clamp(0.0,2.0).toDouble():m.refraction;
    final specular=local?(m.specular*intensity(_parameters.highlightIntensity)).clamp(0.0,2.0).toDouble():m.specular;
    final values=<double>[size.width,size.height,local?halfWidth:g.distance,local?halfHeight:g.blend,local ? .20 : g.radius,
      m.height,m.ior,m.roughness,refraction,specular,
      m.absorption.$1,m.absorption.$2,m.absorption.$3,3,local?corner:(g.organic?1:0),
      m.bodyDepth,m.softHighlight,m.internalBend];
    for(var i=0;i<values.length;i++){shader.setFloat(i,values[i]);}
    if(local){
      shader.setFloat(18,_componentGeometry.legacyFlat?1.0:.32);
      shader.setFloat(19,switch(_componentGeometry.profile){
        FMLiquidComponentProfile.radialDome=>2.0,
        FMLiquidComponentProfile.rounded=>1.0,
        _=>0.0,
      });
    }
    shader.setImageSampler(0,scene);
    canvas.drawRect(Offset.zero&size,Paint()..shader=shader);
  }
  void _paintFallback(Canvas canvas,Size size){
    final rect=Offset.zero&size;
    final shape=RRect.fromRectAndRadius(rect.deflate(size.shortestSide>=4?1:0),
      Radius.circular(math.min(_componentGeometry.cornerRadius,size.shortestSide/2)));
    canvas.drawRRect(shape,Paint()..color=_dark?const Color(0xd04b6279):const Color(0xd0c5d9e9));
    canvas.drawRRect(shape,Paint()..color=const Color(0x99ffffff)
      ..style=PaintingStyle.stroke..strokeWidth=1);
  }
  @override
  void detach(){
    _attached=false;_scene?.dispose();_scene=null;
  }
  @override
  void dispose(){
    if(_disposed)return;
    detach();_disposed=true;_shader?.dispose();
  }
}
