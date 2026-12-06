import 'motion_contract.dart';
import 'trajectories.dart';

enum FMMotionStatus { idle, running, paused, completed, cancelled }

/// Explicitly stepped scalar motion lifecycle. No ticker or renderer ownership.
class FMMotionController {
  FMMotionController({double initialValue = 0})
      : _sample = FMMotionSample(value: initialValue, velocity: 0);

  FMMotionSample _sample;
  FMMotionTrajectory? _trajectory;
  Duration _elapsed = Duration.zero;
  FMMotionStatus _status = FMMotionStatus.idle;
  double? _target;

  FMMotionSample get sample => _sample;
  Duration get elapsed => _elapsed;
  FMMotionStatus get status => _status;
  bool get needsFrame => _status == FMMotionStatus.running;

  /// Retarget from the current position and signed velocity, even when paused.
  /// Invalid requests leave the existing motion untouched.
  void springTo(double target, FMMotionPhysics physics) {
    final next = FMSpringTrajectory(initial: _sample, target: target, physics: physics);
    _start(next, target);
  }

  /// Cubic Hermite trajectory preserves incoming velocity and ends at rest.
  void curveTo(double target, Duration duration) {
    final next = _HermiteTrajectory(_sample, target, duration);
    _start(next, target);
  }

  void _start(FMMotionTrajectory next, double target) {
    final first = next.sample(Duration.zero);
    _trajectory = next;
    _target = target;
    _elapsed = Duration.zero;
    _sample = first;
    _status = FMMotionStatus.running;
  }

  void advance(Duration delta) {
    if (delta.isNegative) throw ArgumentError.value(delta, 'delta');
    if (!needsFrame || delta == Duration.zero) return;
    final nextElapsed = _elapsed + delta;
    final trajectory = _trajectory!;
    final next = trajectory.sample(nextElapsed);
    final complete = trajectory.isComplete(nextElapsed);
    _elapsed = nextElapsed;
    _sample = complete ? FMMotionSample(value: _target!, velocity: 0) : next;
    if (complete) {
      _trajectory = null;
      _status = FMMotionStatus.completed;
    }
  }

  /// Complete active or paused motion at its semantic target, at rest.
  /// Used by accessibility policy without inventing a new trajectory.
  void completeImmediately() {
    if (_status != FMMotionStatus.running && _status != FMMotionStatus.paused) return;
    _sample = FMMotionSample(value: _target!, velocity: 0);
    _trajectory = null;
    _status = FMMotionStatus.completed;
  }

  void pause() {
    if (needsFrame) _status = FMMotionStatus.paused;
  }

  void resume() {
    if (_status == FMMotionStatus.paused) _status = FMMotionStatus.running;
  }

  /// Cancellation intentionally stops velocity and retains current position.
  void cancel() {
    if (_status != FMMotionStatus.running && _status != FMMotionStatus.paused) return;
    _sample = FMMotionSample(value: _sample.value, velocity: 0);
    _trajectory = null;
    _target = null;
    _status = FMMotionStatus.cancelled;
  }

  void snapTo(double value) {
    final next = FMMotionSample(value: value, velocity: 0);
    _sample = next;
    _trajectory = null;
    _target = null;
    _elapsed = Duration.zero;
    _status = FMMotionStatus.idle;
  }
}

class _HermiteTrajectory implements FMMotionTrajectory {
  _HermiteTrajectory(this.initial, this.target, this.duration) {
    if (!target.isFinite || duration <= Duration.zero) {
      throw ArgumentError('Invalid curve target or duration');
    }
  }
  final FMMotionSample initial;
  final double target;
  final Duration duration;

  @override
  FMMotionSample sample(Duration elapsed) {
    if (elapsed.isNegative) throw ArgumentError.value(elapsed);
    if (elapsed == Duration.zero) return initial;
    if (elapsed >= duration) return FMMotionSample(value: target, velocity: 0);
    final seconds = duration.inMicroseconds / Duration.microsecondsPerSecond;
    final u = elapsed.inMicroseconds / duration.inMicroseconds;
    final u2 = u*u, u3 = u2*u;
    final displacement = target - initial.value;
    final tangent = initial.velocity * seconds;
    return FMMotionSample(
      value: initial.value + (3*u2-2*u3)*displacement + (u3-2*u2+u)*tangent,
      velocity: ((6*u-6*u2)*displacement + (3*u2-4*u+1)*tangent)/seconds,
    );
  }

  @override
  bool isComplete(Duration elapsed) {
    if (elapsed.isNegative) throw ArgumentError.value(elapsed);
    return elapsed >= duration;
  }
}
