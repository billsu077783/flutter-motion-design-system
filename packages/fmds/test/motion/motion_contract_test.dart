import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';

void main() {
  test('clock is deterministic across frame partitions', () {
    final a = FMMotionClock();
    final b = FMMotionClock();
    for (var i = 0; i < 60; i++) {
      a.advance(const Duration(milliseconds: 10));
    }
    b.advance(const Duration(milliseconds: 600));
    expect(a.elapsed, b.elapsed);
    expect(() => a.advance(const Duration(microseconds: -1)), throwsArgumentError);
    expect(a.elapsed, b.elapsed);
    a.reset();
    expect(a.elapsed, Duration.zero);
  });
  test('samples preserve signed velocity and reject nonfinite values', () {
    expect(FMMotionSample(value: 2, velocity: -3).velocity, -3);
    expect(() => FMMotionSample(value: double.nan, velocity: 0), throwsArgumentError);
    expect(() => FMMotionSample(value: 0, velocity: double.infinity), throwsArgumentError);
  });
  test('physical coefficients reject invalid values', () {
    expect(FMMotionPhysics(mass: 1, stiffness: 180, damping: 0).damping, 0);
    for (final invalid in [0.0, -1.0, double.nan, double.infinity]) {
      expect(() => FMMotionPhysics(mass: invalid, stiffness: 180, damping: 12), throwsArgumentError);
      expect(() => FMMotionPhysics(mass: 1, stiffness: invalid, damping: 12), throwsArgumentError);
    }
    expect(() => FMMotionPhysics(mass: 1, stiffness: 180, damping: -1), throwsArgumentError);
    expect(() => FMMotionPhysics(mass: 1, stiffness: 180, damping: double.nan), throwsArgumentError);
  });
}
