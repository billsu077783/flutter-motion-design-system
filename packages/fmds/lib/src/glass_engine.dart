import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'engine.dart';
import 'spring.dart';
import 'scene_texture.dart';

import 'glass_material.dart';
export 'glass_material.dart';
class _GlassPainter extends CustomPainter{_GlassPainter(this.image,this.soft,this.shader,this.p,this.progress,this.dark,this.model,this.environment,this.diagnostic,this.profile,this.dual,{this.componentRadius, this.componentHalfSize = const Size(124, 33), this.opticalViewport = const Size(320, 200)});final Size opticalViewport;final double? componentRadius;final Size componentHalfSize;final Map<String,double> dual;final int profile;final int diagnostic;final ui.Image image,soft,environment;final ui.FragmentShader shader;final Map<String,double> p;final double progress,model;final bool dark;@override void paint(Canvas c,Size s){final values=[s.width,s.height,progress,dark?1.0:0.0,model==0?diagnostic.toDouble():model,for(final k in ['ior','roughness','thickness','transmission','envMapIntensity','bevel','depth','tint','angle','exposure','blur','rimLight','shadow','crown','refraction','highlight','bevelWidth','fresnel','contrast','dispersion','edgeHighlight','highlightWidth','surfaceReflection','ambientLift','refractionDetail']) k=='angle'?p[k]!*math.pi/180:p[k]!];for(int i=0;i<values.length;i++){shader.setFloat(i,values[i]);}if(model==0){shader.setFloat(values.length,profile.toDouble());int j=values.length+1;for(final key in [...dualSpecs.keys,...adaptiveSpecs.keys]){shader.setFloat(j++,dual[key]!);}if(componentRadius!=null){shader.setFloat(j++,componentHalfSize.width);shader.setFloat(j++,componentHalfSize.height);shader.setFloat(j++,componentRadius!);shader.setFloat(j++,opticalViewport.width);shader.setFloat(j++,opticalViewport.height);}}shader.setImageSampler(0,image);shader.setImageSampler(1,soft);if(model==0)shader.setImageSampler(2,environment);c.drawRect(Offset.zero&s,Paint()..shader=shader);}@override bool shouldRepaint(covariant _GlassPainter oldDelegate)=>true;}


/// Shared shader program; each renderer owns its own shader.
/// Renderers retain independent scene texture handles.
class FMGlassEngine implements FMEngine {
  FMGlassEngine({this.shaderAsset = 'packages/fmds/shaders/component_glass.frag', this.spring = const FMSpringParameters(), this.geometry = const FMGlassGeometry(), FMGlassMaterial? material}) : material = material ?? FMGlassMaterial();
  final String shaderAsset;
  final FMGlassMaterial material;
  final FMGlassGeometry geometry;
  final FMSpringParameters spring;
  ui.FragmentProgram? _program;
  bool _disposed = false;
  Future<void>? _initializing;
  @override
  final manifest = FMEngineManifest(id: 'glass', version: '1.0.0',
      components: {FMComponentKind.button, FMComponentKind.card});
  @override
  Future<void> initialize() async {
    if (_disposed) throw StateError('Glass engine disposed');
    if (_program != null) return;
    await (_initializing ??= _loadProgram());
  }
  Future<void> _loadProgram() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(shaderAsset);
      if (_disposed) throw StateError('Glass engine disposed');
      _program = program;
    } finally {
      _initializing = null;
    }
  }
  @override
  FMGlassRenderer createRenderer(FMComponentKind kind) {
    final program = _program;
    if (_disposed || program == null || !manifest.components.contains(kind)) {
      throw StateError('Glass engine unavailable for $kind');
    }
    return FMGlassRenderer(program.fragmentShader(), spring: spring, geometry: geometry, material: material);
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
  const FMGlassGeometry({this.halfSize = const Size(124, 33), this.radius = 28.8, this.opticalViewport = referenceSize});
  final Size halfSize;
  final double radius;
  final Size opticalViewport;
  /// Converts logical component dimensions into the existing optical viewport.
  factory FMGlassGeometry.fromLayout(Size viewport, Size component, double cornerRadius) {
    if (viewport.isEmpty || component.isEmpty || !viewport.isFinite ||
        !component.isFinite || !cornerRadius.isFinite || cornerRadius < 0 ||
        component.width > viewport.width || component.height > viewport.height) {
      throw ArgumentError('Invalid glass layout geometry');
    }
    final scale = referenceSize.width / viewport.width;
    return FMGlassGeometry(
      halfSize: Size(component.width * scale / 2, component.height * scale / 2),
      radius: math.min(cornerRadius, component.shortestSide / 2) * scale,
      opticalViewport: Size(viewport.width * scale, viewport.height * scale),
    );
  }
  /// Resolves the centered material bounds in a viewport of the same aspect ratio.
  Rect layoutBounds(Size viewport) {
    if (viewport.isEmpty || !viewport.isFinite) {
      throw ArgumentError('Invalid glass viewport');
    }
    final insets = interactionInsets(viewport);
    return Rect.fromLTRB(insets.left, insets.top,
      viewport.width - insets.right, viewport.height - insets.bottom);
  }

  /// Converts the optical radius back into logical pixels.
  double layoutRadius(Size viewport) {
    final bounds = layoutBounds(viewport);
    return math.min(radius * viewport.width / opticalViewport.width,
      bounds.shortestSide / 2);
  }

  static const referenceSize = Size(320, 200);
  EdgeInsets interactionInsets(Size viewport) => EdgeInsets.symmetric(
    horizontal: viewport.width * (0.5 - halfSize.width / opticalViewport.width).clamp(0.0, 0.5).toDouble(),
    vertical: viewport.height * (0.5 - halfSize.height / opticalViewport.height).clamp(0.0, 0.5),
  );
}

class FMGlassRenderer implements FMAnimatedRenderer {
  FMGlassRenderer(this._shader, {this.spring = const FMSpringParameters(), this.geometry = const FMGlassGeometry(), FMGlassMaterial? material}) : material = material ?? FMGlassMaterial();
  FMGlassMaterial material;
  FMGlassGeometry geometry;
  FMSpringParameters spring;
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
  late Map<String, double> optics = material.optics;
  double _material = 1, _highlight = 1, _ambient = 1;
  double _intensity(double value) => value.isFinite ? value.clamp(0.0, 2.0).toDouble() : 1;
  late Map<String, double> lighting = material.lighting;
  void setMaterial(FMGlassMaterial value) {
    if (_disposed) throw StateError('Renderer disposed');
    material = value;
    optics = value.optics;
    lighting = value.lighting;
    _effectiveOptics = null;
  }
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
    _GlassPainter(textures.scene, textures.soft, _shader, _effectiveOptics ??= _resolveOptics(), _spring.value, _dark, 0, textures.environment, 0, 5, lighting, componentRadius: geometry.radius, componentHalfSize: geometry.halfSize, opticalViewport: geometry.opticalViewport).paint(canvas,size);
  }
  @override
  void detach() { _attached = false; _textures?.dispose(); _textures = null; }
  @override
  void dispose() { if (_disposed) return; detach(); _disposed = true; _shader.dispose(); }
}
