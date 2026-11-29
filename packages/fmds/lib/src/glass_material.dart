import 'package:flutter/foundation.dart';

const specs=<String,List<double>>{
'ior':[1,2,.01,1.46],'roughness':[0,.65,.01,.08],'thickness':[0,1.5,.01,.42],'transmission':[0,1,.01,1],'envMapIntensity':[0,4,.05,1.5],'bevel':[.02,.32,.01,.16],'depth':[.05,.5,.01,.20],'tint':[0,.8,.01,0],'angle':[0,360,1,315],'exposure':[.5,2,.05,1.15],'blur':[0,18,.5,5],'rimLight':[0,1,.05,.65],'shadow':[0,.6,.02,.22],'crown':[0,.15,.005,.06],'refraction':[0,48,1,24],'highlight':[0,1.5,.05,.85],'mass':[.5,3,.1,1],'stiffness':[60,380,1,180],'damping':[4,70,1,12],'bevelWidth':[.05,.45,.01,.18],'fresnel':[0,1,.05,.65],'contrast':[0,1,.05,.22],'dispersion':[0,.3,.01,.05],'edgeHighlight':[0,2,.05,1.35],'highlightWidth':[.02,.5,.01,.18],'surfaceReflection':[0,.6,.01,.18],'ambientLift':[0,.4,.01,.10],'refractionDetail':[0,1,.05,.25]};
const dualSpecs=<String,List<double>>{'topReflection':[0,1.5,.05,.85],'bottomReflection':[0,1.5,.05,.55],'sideReflection':[0,1.5,.05,.20],'softReflection':[0,.4,.01,.12],'surfaceCurvature':[0,.08,.005,.025],'surfaceFalloff':[0,1,.05,.65]};
const adaptiveSpecs=<String,List<double>>{'reflectionWidth':[.5,3,.1,1.2],'reflectionFalloff':[1,4,.1,2],'adaptiveContrast':[0,1,.05,.65],'darkEdgeStrength':[0,.4,.01,.12]};
const thinDefaults=<String,double>{'thickness':.18,'bevel':.07,'depth':.08,'crown':.015,'highlightWidth':.06,'surfaceReflection':.08,'ambientLift':.02,'shadow':.08,'contrast':.08};


enum FMGlassParameter { ior, roughness, thickness, transmission, envMapIntensity, bevel, depth, tint, angle, exposure, blur, rimLight, shadow, crown, refraction, highlight, bevelWidth, fresnel, contrast, dispersion, edgeHighlight, highlightWidth, surfaceReflection, ambientLift, refractionDetail, topReflection, bottomReflection, sideReflection, softReflection, surfaceCurvature, surfaceFalloff, reflectionWidth, reflectionFalloff, adaptiveContrast, darkEdgeStrength }

/// Immutable, validated optical overrides. Legacy string maps exist only at the shader boundary.
@immutable
class FMGlassMaterial {
  FMGlassMaterial({Map<FMGlassParameter, double> overrides = const {}})
      : overrides = Map.unmodifiable(overrides) {
    for (final entry in this.overrides.entries) {
      final range = specs[entry.key.name] ?? dualSpecs[entry.key.name] ?? adaptiveSpecs[entry.key.name]!;
      if (!entry.value.isFinite || entry.value < range[0] || entry.value > range[1]) {
        throw ArgumentError.value(entry.value, entry.key.name);
      }
    }
  }
  final Map<FMGlassParameter, double> overrides;
  Map<String, double> get optics => Map.unmodifiable({
    for (final e in specs.entries) if (!const {'mass','stiffness','damping'}.contains(e.key)) e.key: e.value[3],
    for (final e in overrides.entries) if (specs.containsKey(e.key.name)) e.key.name: e.value,
  });
  Map<String, double> get lighting => Map.unmodifiable({
    ...dualSpecs.map((k,v) => MapEntry(k,v[3])),
    ...adaptiveSpecs.map((k,v) => MapEntry(k,v[3])), 'bottomReflection': .75,
    for (final e in overrides.entries) if (!specs.containsKey(e.key.name)) e.key.name: e.value,
  });
}
