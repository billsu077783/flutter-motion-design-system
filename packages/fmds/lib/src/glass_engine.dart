import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'engine.dart';
import 'spring.dart';
import 'glass_motion.dart';
import 'scene_texture.dart';

import 'glass_material.dart';
export 'glass_material.dart';
class _GlassPainter extends CustomPainter{_GlassPainter(this.image,this.soft,this.shader,this.p,this.progress,this.dark,this.model,this.environment,this.diagnostic,this.profile,this.dual,{this.componentRadius, this.componentHalfSize = const Size(124, 33), this.opticalViewport = const Size(320, 200)});final Size opticalViewport;final double? componentRadius;final Size componentHalfSize;final Map<String,double> dual;final int profile;final int diagnostic;final ui.Image image,soft,environment;final ui.FragmentShader shader;final Map<String,double> p;final double progress,model;final bool dark;@override void paint(Canvas c,Size s){final values=[s.width,s.height,progress,dark?1.0:0.0,model==0?diagnostic.toDouble():model,for(final k in ['ior','roughness','thickness','transmission','envMapIntensity','bevel','depth','tint','angle','exposure','blur','rimLight','shadow','crown','refraction','highlight','bevelWidth','fresnel','contrast','dispersion','edgeHighlight','highlightWidth','surfaceReflection','ambientLift','refractionDetail']) k=='angle'?p[k]!*math.pi/180:p[k]!];for(int i=0;i<values.length;i++){shader.setFloat(i,values[i]);}if(model==0){shader.setFloat(values.length,profile.toDouble());int j=values.length+1;for(final key in [...dualSpecs.keys,...adaptiveSpecs.keys]){shader.setFloat(j++,dual[key]!);}if(componentRadius!=null){shader.setFloat(j++,componentHalfSize.width);shader.setFloat(j++,componentHalfSize.height);shader.setFloat(j++,componentRadius!);shader.setFloat(j++,opticalViewport.width);shader.setFloat(j++,opticalViewport.height);}}shader.setImageSampler(0,image);shader.setImageSampler(1,soft);if(model==0)shader.setImageSampler(2,environment);c.drawRect(Offset.zero&s,Paint()..shader=shader);}@override bool shouldRepaint(covariant _GlassPainter oldDelegate)=>true;}


/// Shared shader program; each renderer owns its own shader.
/// Renderers retain independent scene texture handles.
class FMGlassEngine implements FMEngine {
  FMGlassEngine({this.shaderAsset = 'packages/fmds/shaders/component_glass.frag', this.spring = const FMSpringParameters(), this.geometry = const FMGlassGeometry(), FMGlassMaterial? material, this.allowShaderFallback = true}) : material = material ?? FMGlassMaterial();
  final String shaderAsset;
  final bool allowShaderFallback;
  Object? _shaderError;
  Object? get shaderError => _shaderError;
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
      _shaderError = null;
    } catch (error) {
      if (_disposed || !allowShaderFallback) rethrow;
      _shaderError = error;
    } finally {
      _initializing = null;
    }
  }
  @override
  FMGlassRenderer createRenderer(FMComponentKind kind) {
    final program = _program;
    if (_disposed || (program == null && _shaderError == null) || !manifest.components.contains(kind)) {
      throw StateError('Glass engine unavailable for $kind');
    }
    return FMGlassRenderer(program?.fragmentShader(), spring: spring, geometry: geometry, material: material);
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
  final ui.FragmentShader? _shader;
  FMQuality _quality = FMQuality.high;
  FMQuality get requestedQuality => _quality;
  bool get usingFallback => _quality == FMQuality.low || _shader == null || _textures == null;
  String? get fallbackReason => _quality == FMQuality.low ? 'low quality' : _shader == null ? 'shader unavailable' : _textures == null ? 'scene unavailable' : null;
  bool _attached = false, _disposed = false;
  final FMGlassMotion _motion = FMGlassMotion();
  @override
  bool get needsFrame => _motion.needsFrame;
  @override
  void advance(double seconds) {
    if (!_attached || _disposed) return;
    _motion.advance(seconds, spring);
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
    _replaceScene(FMSceneTextures(scene, soft, environment), dark);
  }

  /// Retain a shared, viewport-aligned scene snapshot. The caller keeps its
  /// own lease and may release it independently of this renderer. Shader and
  /// material state remain renderer-local; only immutable image handles share.
  void setSceneTextures(FMSceneTextures textures, {bool dark = false}) {
    if (_disposed) throw StateError('Renderer disposed');
    _replaceScene(textures.retain(), dark);
  }

  void _replaceScene(FMSceneTextures next, bool dark) {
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
    _quality = parameters.quality;
    _material = _intensity(parameters.materialIntensity);
    _highlight = _intensity(parameters.highlightIntensity);
    _ambient = _intensity(parameters.ambientIntensity);
    _motion.update(state, parameters);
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
    if (_quality == FMQuality.medium) {
      p['dispersion'] = 0;
      p['refractionDetail'] = 0;
      p['envMapIntensity'] = p['envMapIntensity']! * .65;
    }
    return Map.unmodifiable(_enabled ? p : fmGlassDisabledOptics(p));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final textures = _textures;
    if (!_attached || _disposed || size.isEmpty || !size.isFinite) return;
    final shader = _shader;
    if (usingFallback || textures == null || shader == null) {
      _paintFallback(canvas, size);
      return;
    }
    _GlassPainter(textures.scene, textures.soft, shader, _effectiveOptics ??= _resolveOptics(), _motion.progress, _dark, 0, textures.environment, 0, 5, lighting, componentRadius: geometry.radius, componentHalfSize: geometry.halfSize, opticalViewport: geometry.opticalViewport).paint(canvas,size);
  }
  /// Texture-free approximation: same centered geometry and motion progress.
  /// Deliberately not optical glass; the host retains interaction and content.
  void _paintFallback(Canvas canvas, Size size) {
    final bounds = geometry.layoutBounds(size);
    final scale = 1 - .14 * _motion.progress.clamp(-.2, 1.2);
    final rect = Rect.fromCenter(center: bounds.center,
      width: bounds.width * scale, height: bounds.height * scale);
    if (rect.isEmpty) return;
    final radius = math.min(geometry.layoutRadius(size), rect.shortestSide / 2);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final fill = _dark
        ? (_enabled ? const Color(0xc04a6079) : const Color(0x98606a78))
        : (_enabled ? const Color(0xb8f2f7ff) : const Color(0x90c8cdd4));
    final edge = _dark ? const Color(0x888ca7bf) : const Color(0xb8ffffff);
    canvas.drawRRect(shape, Paint()..color = fill);
    canvas.drawRRect(shape, Paint()..color = edge
      ..style = PaintingStyle.stroke..strokeWidth = 1);
  }

  @override
  void detach() { _attached = false; _textures?.dispose(); _textures = null; }
  @override
  void dispose() { if (_disposed) return; detach(); _disposed = true; _shader?.dispose(); }
}
