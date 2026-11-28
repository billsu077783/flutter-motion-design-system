import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'engine.dart';
import 'spring.dart';
import 'scene_texture.dart';

const specs=<String,List<double>>{
'ior':[1,2,.01,1.46],'roughness':[0,.65,.01,.08],'thickness':[0,1.5,.01,.42],'transmission':[0,1,.01,1],'envMapIntensity':[0,4,.05,1.5],'bevel':[.02,.32,.01,.16],'depth':[.05,.5,.01,.20],'tint':[0,.8,.01,0],'angle':[0,360,1,315],'exposure':[.5,2,.05,1.15],'blur':[0,18,.5,5],'rimLight':[0,1,.05,.65],'shadow':[0,.6,.02,.22],'crown':[0,.15,.005,.06],'refraction':[0,48,1,24],'highlight':[0,1.5,.05,.85],'mass':[.5,3,.1,1],'stiffness':[60,380,1,180],'damping':[4,70,1,12],'bevelWidth':[.05,.45,.01,.18],'fresnel':[0,1,.05,.65],'contrast':[0,1,.05,.22],'dispersion':[0,.3,.01,.05],'edgeHighlight':[0,2,.05,1.35],'highlightWidth':[.02,.5,.01,.18],'surfaceReflection':[0,.6,.01,.18],'ambientLift':[0,.4,.01,.10],'refractionDetail':[0,1,.05,.25]};
const dualSpecs=<String,List<double>>{'topReflection':[0,1.5,.05,.85],'bottomReflection':[0,1.5,.05,.55],'sideReflection':[0,1.5,.05,.20],'softReflection':[0,.4,.01,.12],'surfaceCurvature':[0,.08,.005,.025],'surfaceFalloff':[0,1,.05,.65]};
const adaptiveSpecs=<String,List<double>>{'reflectionWidth':[.5,3,.1,1.2],'reflectionFalloff':[1,4,.1,2],'adaptiveContrast':[0,1,.05,.65],'darkEdgeStrength':[0,.4,.01,.12]};
const thinDefaults=<String,double>{'thickness':.18,'bevel':.07,'depth':.08,'crown':.015,'highlightWidth':.06,'surfaceReflection':.08,'ambientLift':.02,'shadow':.08,'contrast':.08};

class PortPainter extends CustomPainter{PortPainter(this.image,this.soft,this.shader,this.p,this.progress,this.dark,this.model,this.environment,this.diagnostic,this.profile,this.dual,{this.componentRadius, this.componentHalfSize = const Size(124, 33)});final double? componentRadius;final Size componentHalfSize;final Map<String,double> dual;final int profile;final int diagnostic;final ui.Image image,soft,environment;final ui.FragmentShader shader;final Map<String,double> p;final double progress,model;final bool dark;@override void paint(Canvas c,Size s){final values=[s.width,s.height,progress,dark?1.0:0.0,model==0?diagnostic.toDouble():model,for(final k in ['ior','roughness','thickness','transmission','envMapIntensity','bevel','depth','tint','angle','exposure','blur','rimLight','shadow','crown','refraction','highlight','bevelWidth','fresnel','contrast','dispersion','edgeHighlight','highlightWidth','surfaceReflection','ambientLift','refractionDetail']) k=='angle'?p[k]!*math.pi/180:p[k]!];for(int i=0;i<values.length;i++){shader.setFloat(i,values[i]);}if(model==0){shader.setFloat(values.length,profile.toDouble());int j=values.length+1;for(final key in [...dualSpecs.keys,...adaptiveSpecs.keys]){shader.setFloat(j++,dual[key]!);}if(componentRadius!=null){shader.setFloat(j++,componentHalfSize.width);shader.setFloat(j++,componentHalfSize.height);shader.setFloat(j++,componentRadius!);}}shader.setImageSampler(0,image);shader.setImageSampler(1,soft);if(model==0)shader.setImageSampler(2,environment);c.drawRect(Offset.zero&s,Paint()..shader=shader);}@override bool shouldRepaint(covariant PortPainter oldDelegate)=>true;}


/// Shared shader program; each renderer owns its own shader.
/// Renderers retain independent scene texture handles.
class FMGlassEngine implements FMEngine {
  FMGlassEngine({this.spring = const FMSpringParameters(), this.geometry = const FMGlassGeometry()});
  final FMGlassGeometry geometry;
  final FMSpringParameters spring;
  ui.FragmentProgram? _program;
  bool _disposed = false;
  @override
  final manifest = FMEngineManifest(id: 'glass', version: '1.0.0',
      components: {FMComponentKind.button, FMComponentKind.card});
  @override
  Future<void> initialize() async {
    if (_disposed) throw StateError('Glass engine disposed');
    if (_program != null) return;
    final program = await ui.FragmentProgram.fromAsset('shaders/component_glass.frag');
    if (_disposed) throw StateError('Glass engine disposed');
    _program = program;
  }
  @override
  FMGlassRenderer createRenderer(FMComponentKind kind) {
    final program = _program;
    if (_disposed || program == null || !manifest.components.contains(kind)) {
      throw StateError('Glass engine unavailable for $kind');
    }
    return FMGlassRenderer(program.fragmentShader(), spring: spring, geometry: geometry);
  }
  @override
  void dispose() { _disposed = true; _program = null; }
}

/// Disabled material profile, applied to a fresh effective parameter map.
Map<String, double> fmGlassDisabledOptics(Map<String, double> normal) {
  final p = Map<String, double>.of(normal);
  const factors = {'refraction': .35, 'edgeHighlight': .30,
    'surfaceReflection': .40, 'envMapIntensity': .50,
    'dispersion': 0.0, 'shadow': .50};
  for (final entry in factors.entries) {
    p[entry.key] = p[entry.key]! * entry.value;
  }
  p['roughness'] = math.max(p['roughness']!, .22);
  p['tint'] = math.max(p['tint']!, .18);
  return p;
}

/// Geometry in the optical reference coordinate system, independent of layout pixels.
@immutable
class FMGlassGeometry {
  const FMGlassGeometry({this.halfSize = const Size(124, 33), this.radius = 28.8});
  final Size halfSize;
  final double radius;
}

class FMGlassRenderer implements FMAnimatedRenderer {
  FMGlassRenderer(this._shader, {this.spring = const FMSpringParameters(), this.geometry = const FMGlassGeometry()});
  final FMGlassGeometry geometry;
  final FMSpringParameters spring;
  final ui.FragmentShader _shader;
  bool _attached = false, _disposed = false;
  final FMSpring _spring = FMSpring();
  bool _releasePending = false;
  double _speed = 1;
  @override
  bool get needsFrame => !_spring.settled;
  @override
  void advance(double seconds) {
    if (!_attached || _disposed) return;
    _spring.advance(seconds * _speed, mass: spring.mass,
      stiffness: spring.stiffness, damping: spring.damping);
    if (_releasePending && (_spring.value >= .65 || _spring.settled)) {
      _releasePending = false;
      _spring.target = 0;
    }
  }
  FMSceneTextures? _textures;
  bool _dark = false, _enabled = true;
  final optics = Map<String, double>.unmodifiable({for (final e in specs.entries)
    if (!const {'mass', 'stiffness', 'damping'}.contains(e.key)) e.key: e.value[3]});
  double _material = 1, _highlight = 1, _ambient = 1;
  double _intensity(double value) => value.isFinite ? value.clamp(0.0, 2.0).toDouble() : 1;
  final lighting = Map<String, double>.unmodifiable({...dualSpecs.map((k,v)=>MapEntry(k,v[3])),
    ...adaptiveSpecs.map((k,v)=>MapEntry(k,v[3])), 'bottomReflection': .75});
  void setScene(ui.Image scene, ui.Image soft, ui.Image environment, {bool dark = false}) {
    if (_disposed) throw StateError('Renderer disposed');
    final next = FMSceneTextures(scene, soft, environment);
    final previous = _textures;
    _textures = next;
    _dark = dark;
    previous?.dispose();
  }
  @override
  void attach() {
    if (_disposed) throw StateError('Renderer disposed');
    _attached = true;
  }
  @override
  Size measure(BoxConstraints constraints, Size contentSize) => constraints.constrain(contentSize);
  @override
  void update(FMComponentState state, FMParameters parameters) {
    _effectiveOptics = null;
    _enabled = state.enabled;
    _material = _intensity(parameters.materialIntensity);
    _highlight = _intensity(parameters.highlightIntensity);
    _ambient = _intensity(parameters.ambientIntensity);
    _speed = parameters.animationSpeed.isFinite ? parameters.animationSpeed.clamp(0.1, 4.0).toDouble() : 1;
    final target = state.enabled && state.pressed ? _intensity(parameters.motionIntensity).clamp(0.0,1.0).toDouble() : 0.0;
    if (!parameters.reducedMotion && state.enabled && target == 0 && _spring.target > 0 && _spring.value < .65) {
      _releasePending = true;
    } else if (!_releasePending || target > 0 || !state.enabled || parameters.reducedMotion) {
      _releasePending = false;
      _spring.target = target;
    }
    if (parameters.reducedMotion || !state.enabled) _spring.snap(target);
  }
  Map<String, double>? _effectiveOptics;

  Map<String, double> _resolveOptics() {
    final p = {...optics, for(final e in thinDefaults.entries)
      e.key: (optics[e.key]! + e.value - specs[e.key]![3]).clamp(specs[e.key]![0], specs[e.key]![1]).toDouble()};
    for (final key in ['refraction', 'dispersion']) {
      p[key] = (p[key]! * _material).clamp(specs[key]![0], specs[key]![1]).toDouble();
    }
    for (final key in ['highlight', 'edgeHighlight', 'rimLight']) {
      p[key] = (p[key]! * _highlight).clamp(specs[key]![0], specs[key]![1]).toDouble();
    }
    p['ambientLift'] = (p['ambientLift']! * _ambient).clamp(0.0, specs['ambientLift']![1]).toDouble();
    return Map.unmodifiable(_enabled ? p : fmGlassDisabledOptics(p));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final textures = _textures;
    if (!_attached || _disposed || textures == null) return;
    PortPainter(textures.scene, textures.soft, _shader, _effectiveOptics ??= _resolveOptics(), _spring.value, _dark, 0, textures.environment, 0, 5, lighting, componentRadius: geometry.radius, componentHalfSize: geometry.halfSize).paint(canvas,size);
  }
  @override
  void detach() { _attached = false; _textures?.dispose(); _textures = null; }
  @override
  void dispose() { if (_disposed) return; detach(); _disposed = true; _shader.dispose(); }
}
