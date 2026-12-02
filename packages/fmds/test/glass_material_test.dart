import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:fmds/fmds.dart';

void main() {
  test('centered geometry round trips logical bounds and radius', () {
    for (final viewport in [const Size(200, 400), const Size(600, 180), const Size(320, 200)]) {
      for (final component in [const Size(120, 60), const Size(20, 120), const Size(40, 40)]) {
        final geometry = FMGlassGeometry.fromLayout(viewport, component, 100);
        final bounds = geometry.layoutBounds(viewport);
        expect(bounds.width, closeTo(component.width, .0001));
        expect(bounds.height, closeTo(component.height, .0001));
        expect(bounds.center.dx, closeTo(viewport.width / 2, .0001));
        expect(bounds.center.dy, closeTo(viewport.height / 2, .0001));
        expect(geometry.layoutRadius(viewport), closeTo(component.shortestSide / 2, .0001));
      }
    }
  });

  test('layout conversion rejects empty and nonfinite viewports', () {
    const geometry = FMGlassGeometry();
    expect(() => geometry.layoutBounds(Size.zero), throwsArgumentError);
    expect(() => geometry.layoutRadius(const Size(double.infinity, 200)), throwsArgumentError);
  });

  test('layout radius is bounded by the shortest component side', () {
    final geometry = FMGlassGeometry.fromLayout(
      const Size(320, 200), const Size(100, 20), 100);
    expect(geometry.radius, 10);
    expect(geometry.halfSize, const Size(50, 10));
    expect(geometry.interactionInsets(const Size(320, 200)),
      const EdgeInsets.symmetric(horizontal: 110, vertical: 90));
  });

  test('layout geometry preserves uniform scale in tall and wide viewports', () {
    for (final viewport in [const Size(200, 400), const Size(600, 180)]) {
      const component = Size(120, 60);
      final geometry = FMGlassGeometry.fromLayout(viewport, component, 20);
      final insets = geometry.interactionInsets(viewport);
      expect(viewport.width - insets.horizontal, closeTo(120, .0001));
      expect(viewport.height - insets.vertical, closeTo(60, .0001));
      expect(geometry.halfSize.width / geometry.halfSize.height, 2);
      expect(geometry.radius / geometry.halfSize.height, closeTo(2 / 3, .0001));
    }
  });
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
