import 'dart:math' as math;
import 'motion_contract.dart';

double _seconds(Duration elapsed) {
  if (elapsed.isNegative) throw ArgumentError.value(elapsed);
  return elapsed.inMicroseconds / Duration.microsecondsPerSecond;
}

/// Analytic damped oscillator, independent of frame partition.
class FMSpringTrajectory implements FMMotionTrajectory {
  FMSpringTrajectory({required this.initial, required this.target, required this.physics,
    this.positionTolerance = .001, this.velocityTolerance = .005}) {
    if (!target.isFinite || !positionTolerance.isFinite || positionTolerance <= 0 ||
        !velocityTolerance.isFinite || velocityTolerance <= 0) {
      throw ArgumentError('Invalid spring trajectory');
    }
  }
  final FMMotionSample initial;
  final double target, positionTolerance, velocityTolerance;
  final FMMotionPhysics physics;
  @override
  FMMotionSample sample(Duration elapsed) {
    final t = _seconds(elapsed);
    if (t == 0) return initial;
    final x = initial.value - target, v = initial.velocity;
    final a = physics.damping / (2 * physics.mass);
    final w2 = physics.stiffness / physics.mass;
    final d = w2 - a * a;
    double y, dy;
    if (d.abs() <= 1e-10 * math.max(w2, a*a)) {
      final c = v + a*x, e = math.exp(-a*t);
      y = e*(x+c*t);
      dy = e*(c-a*(x+c*t));
    } else if (d > 0) {
      final w = math.sqrt(d), c = (v+a*x)/w;
      final co = math.cos(w*t), si = math.sin(w*t), e = math.exp(-a*t);
      y = e*(x*co+c*si);
      dy = e*(-x*w*si+c*w*co)-a*y;
    } else {
      final q = math.sqrt(-d), r1 = -w2/(a+q), r2 = -a-q;
      final c1 = (v-r2*x)/(r1-r2), c2 = x-c1;
      final e1 = c1*math.exp(r1*t), e2 = c2*math.exp(r2*t);
      y = e1+e2;
      dy = r1*e1+r2*e2;
    }
    return FMMotionSample(value: target+y, velocity: dy);
  }
  @override
  bool isComplete(Duration elapsed) {
    final s = sample(elapsed);
    return (s.value-target).abs() <= positionTolerance && s.velocity.abs() <= velocityTolerance;
  }
}

enum FMMotionCurve { linear, smoothStep }

/// Finite-duration curve with analytic velocity.
class FMCurveTrajectory implements FMMotionTrajectory {
  FMCurveTrajectory({required this.from, required this.to, required this.duration,
    this.curve = FMMotionCurve.smoothStep}) {
    if (!from.isFinite || !to.isFinite || duration <= Duration.zero) {
      throw ArgumentError('Invalid curve trajectory');
    }
  }
  final double from, to;
  final Duration duration;
  final FMMotionCurve curve;
  @override
  FMMotionSample sample(Duration elapsed) {
    final t = _seconds(elapsed), total = _seconds(duration);
    if (elapsed >= duration) return FMMotionSample(value: to, velocity: 0);
    final u = t/total;
    final f = curve == FMMotionCurve.linear ? u : u*u*(3-2*u);
    final derivative = curve == FMMotionCurve.linear ? 1.0 : 6*u*(1-u);
    return FMMotionSample(value: from+(to-from)*f, velocity: (to-from)*derivative/total);
  }
  @override
  bool isComplete(Duration elapsed) {
    _seconds(elapsed);
    return elapsed >= duration;
  }
}
