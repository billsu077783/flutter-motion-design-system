import 'package:flutter/foundation.dart';

/// Frozen C2 defaults; geometry and material are independent.
@immutable
class FMLiquidMaterial {
  const FMLiquidMaterial._(this.height,this.ior,this.roughness,this.refraction,
    this.specular,this.absorption,this.bodyDepth,this.softHighlight,this.internalBend);
  factory FMLiquidMaterial({
    double height=.12,double ior=1.333,double roughness=.08,
    double refraction=1,double specular=1,
    (double,double,double) absorption=(.025,.012,.006),
    double bodyDepth=.65,double softHighlight=.65,double internalBend=.70,
  }){
    _range(height,.025,.30);_range(ior,1.01,1.7);_range(roughness,.02,.65);
    _range(refraction,0,2);_range(specular,0,2);
    for(final v in [absorption.$1,absorption.$2,absorption.$3]){_range(v,0,4);}
    _range(bodyDepth,0,1);_range(softHighlight,0,1);_range(internalBend,0,1);
    return FMLiquidMaterial._(height,ior,roughness,refraction,specular,
      absorption,bodyDepth,softHighlight,internalBend);
  }
  static const water=FMLiquidMaterial._(.12,1.333,.08,1,1,(.025,.012,.006),.65,.65,.70);
  static const gel=FMLiquidMaterial._(.24,1.42,.12,1,1,(1.65,.40,.045),.65,.65,.70);
  static const amber=FMLiquidMaterial._(.19,1.46,.05,1,1,(.035,.55,2.6),.65,.65,.70);
  final double height,ior,roughness,refraction,specular,bodyDepth,softHighlight,internalBend;
  final (double,double,double) absorption;
}

@immutable
class FMLiquidGeometry {
  const FMLiquidGeometry._(this.distance,this.blend,this.radius,this.organic);
  factory FMLiquidGeometry({double distance=.43,double blend=.13,
    double radius=.20,bool organic=true}){
    _range(distance,0,.85);_range(blend,.005,.3);_range(radius,.1,.25);
    return FMLiquidGeometry._(distance,blend,radius,organic);
  }
  static const reference=FMLiquidGeometry._(.43,.13,.20,true);
  final double distance,blend,radius;
  final bool organic;
}

void _range(double v,double min,double max){
  if(!v.isFinite||v<min||v>max)throw ArgumentError.value(v,'value','Expected [$min,$max]');
}

/// Component height-field profiles. Older profiles remain selectable for
/// exact same-geometry comparison; material and silhouette are independent.
enum FMLiquidComponentProfile { original, curved, rounded, radialDome }

/// Component-local shape, in logical pixels. The optical droplet reference
/// geometry remains separate and unchanged.
@immutable
class FMLiquidComponentGeometry {
  const FMLiquidComponentGeometry._(this.cornerRadius,this.profile);
  factory FMLiquidComponentGeometry({double cornerRadius=22,bool legacyFlat=false,
    FMLiquidComponentProfile? profile}){
    if(!cornerRadius.isFinite||cornerRadius<0){
      throw ArgumentError.value(cornerRadius,'cornerRadius');
    }
    return FMLiquidComponentGeometry._(cornerRadius,
      profile??(legacyFlat?FMLiquidComponentProfile.original:FMLiquidComponentProfile.curved));
  }
  static const standard=FMLiquidComponentGeometry._(22,FMLiquidComponentProfile.curved);
  final double cornerRadius;
  /// Diagnostic comparison with the original E03 component adaptation.
  final FMLiquidComponentProfile profile;
  bool get legacyFlat=>profile==FMLiquidComponentProfile.original;
}
