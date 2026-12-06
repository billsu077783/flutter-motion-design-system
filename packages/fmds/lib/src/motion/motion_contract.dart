/// Material-independent motion samples. Velocity is value units per second.
class FMMotionSample {
  FMMotionSample({required this.value, required this.velocity}) {
    if (!value.isFinite || !velocity.isFinite) {
      throw ArgumentError('Motion sample must be finite');
    }
  }
  final double value;
  final double velocity;
}

/// Deterministic elapsed-time sampling; no ticker or rendering ownership.
/// Implementations must return the initial sample at zero elapsed time.
abstract interface class FMMotionTrajectory {
  FMMotionSample sample(Duration elapsed);
  bool isComplete(Duration elapsed);
}

/// Explicit monotonic elapsed time, independent of wall clock and frame rate.
class FMMotionClock {
  Duration _elapsed = Duration.zero;
  Duration get elapsed => _elapsed;

  void advance(Duration delta) {
    if (delta.isNegative) throw ArgumentError.value(delta, 'delta');
    _elapsed += delta;
  }

  void reset() {
    _elapsed = Duration.zero;
  }
}

/// Validated physical coefficients for future motion solvers.
/// Legacy FMSpring remains unchanged until an explicit integration task.
class FMMotionPhysics {
  FMMotionPhysics({required this.mass, required this.stiffness, required this.damping}) {
    if (!mass.isFinite || mass <= 0 ||
        !stiffness.isFinite || stiffness <= 0 ||
        !damping.isFinite || damping < 0) {
      throw ArgumentError('Invalid motion physics');
    }
  }
  final double mass;
  final double stiffness;
  final double damping;
}
