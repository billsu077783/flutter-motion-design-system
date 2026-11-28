import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/fmds/glass_engine.dart';

void main() {
  test('disabled optics attenuate reflection without mutating normal optics', () {
    final normal = specs.map((key, value) => MapEntry(key, value[3]));
    final before = Map<String, double>.of(normal);
    final disabled = fmGlassDisabledOptics(normal);
    expect(normal, before);
    expect(disabled['refraction'], closeTo(normal['refraction']! * .35, .0001));
    expect(disabled['edgeHighlight'], closeTo(normal['edgeHighlight']! * .30, .0001));
    expect(disabled['dispersion'], 0);
    expect(disabled['roughness'], .22);
    expect(disabled['tint'], .18);
    expect(disabled['ior'], normal['ior']);
  });
}
