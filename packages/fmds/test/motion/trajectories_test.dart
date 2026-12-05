import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';

void main() {
  test('spring initial conditions and convergence across damping regimes', () {
    for (final damping in [4.0, 20.0, 40.0]) {
      final spring = FMSpringTrajectory(initial: FMMotionSample(value: 0, velocity: 2),
        target: 1, physics: FMMotionPhysics(mass: 1, stiffness: 100, damping: damping));
      expect(spring.sample(Duration.zero).velocity, 2);
      expect(spring.sample(Duration.zero).value, 0);
      final t = const Duration(milliseconds: 200);
      final a = spring.sample(t);
      final b = spring.sample(t + const Duration(microseconds: 10));
      expect((b.value-a.value)/.00001, closeTo(a.velocity, .01));
      expect(spring.isComplete(const Duration(seconds: 10)), isTrue);
      expect(() => spring.sample(const Duration(milliseconds: -1)), throwsArgumentError);
    }
  });
  test('curve midpoint, velocity and completion', () {
    final curve = FMCurveTrajectory(from: 0, to: 10, duration: const Duration(seconds: 2));
    expect(curve.sample(Duration.zero).velocity, 0);
    final middle = curve.sample(const Duration(seconds: 1));
    expect(middle.value, 5);
    expect(middle.velocity, 7.5);
    expect(curve.isComplete(const Duration(seconds: 1)), isFalse);
    expect(curve.sample(const Duration(seconds: 3)).value, 10);
    expect(curve.sample(const Duration(seconds: 3)).velocity, 0);
    expect(curve.isComplete(const Duration(seconds: 2)), isTrue);
    expect(() => curve.sample(const Duration(milliseconds: -1)), throwsArgumentError);
  });
}
