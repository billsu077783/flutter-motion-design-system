import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:fmds_render_lab/fmds/glass_engine.dart';

void main() {
  test('typed overrides are validated and immutable', () {
    final material = FMGlassMaterial(overrides: {FMGlassParameter.ior: 1.5});
    expect(material.optics['ior'], 1.5);
    expect(() => material.optics['ior'] = 1.2, throwsUnsupportedError);
    expect(() => FMGlassMaterial(overrides: {FMGlassParameter.ior: double.nan}), throwsArgumentError);
  });
  test('reference geometry maps to responsive hit insets', () {
    const geometry = FMGlassGeometry();
    final insets = geometry.interactionInsets(const Size(320,200));
    expect(insets.left, closeTo(36, 0.0001));
    expect(insets.top, closeTo(67, 0.0001));
  });
}
