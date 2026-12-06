import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'liquid_material.dart';

class FMLiquidMaterialPainter extends CustomPainter {
  const FMLiquidMaterialPainter(this.shader,this.distance,this.blend,
    this.radius,this.dark,this.material);
  final ui.FragmentShader shader;
  final double distance,blend,radius;
  final bool dark;
  final FMLiquidMaterial material;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final l=material.light, d=material.dark;
    final values=<double>[size.width,size.height,distance,blend,radius,
      dark ? 1 : 0,l.$1,l.$2,l.$3,d.$1,d.$2,d.$3,
      material.rim,material.falloff,material.highlight,material.opacity];
    for (var i=0;i<values.length;i++) { shader.setFloat(i,values[i]); }
    canvas.drawRect(Offset.zero & size,Paint()..shader=shader);
  }

  @override
  bool shouldRepaint(covariant FMLiquidMaterialPainter old) =>
    shader!=old.shader || distance!=old.distance || blend!=old.blend ||
    radius!=old.radius || dark!=old.dark || material!=old.material;
}
