/// Artistic material parameters, separate from geometry, theme and motion.
class FMLiquidMaterial {
  const FMLiquidMaterial._(this.light, this.dark, this.rim, this.falloff,
      this.highlight, this.opacity);

  final (double, double, double) light, dark;
  final double rim, falloff, highlight, opacity;

  static const reference = FMLiquidMaterial._(
    (.08,.42,.68), (.08,.24,.48), 1,35,1,1);
  static const aqua = FMLiquidMaterial._(
    (.05,.55,.48), (.04,.32,.32), 1.25,45,1.1,.95);
  static const satin = FMLiquidMaterial._(
    (.42,.46,.62), (.24,.26,.43), .45,18,.6,1);
  static const amber = FMLiquidMaterial._(
    (.68,.36,.12), (.48,.21,.08), 1.15,55,1.35,.88);
  static const presets = {
    'Reference': reference, 'Aqua': aqua, 'Satin': satin, 'Amber': amber,
  };

  FMLiquidMaterial copyWith({double? rim, double? falloff,
      double? highlight, double? opacity}) {
    final r = rim ?? this.rim, f = falloff ?? this.falloff,
        h = highlight ?? this.highlight, o = opacity ?? this.opacity;
    check(r,0,2); check(f,10,80); check(h,0,2); check(o,0,1);
    return FMLiquidMaterial._(light,dark,r,f,h,o);
  }

  static void check(double v, double min, double max) {
    if (!v.isFinite || v < min || v > max) throw ArgumentError.value(v);
  }
}
