import 'engine.dart';
import 'spring.dart';

/// Glass interaction policy, independent of material, shader and scene resources.
/// Retains the frozen legacy spring integration until Motion integration is approved.
class FMGlassMotion {
  final FMSpring _spring = FMSpring();
  bool _releasePending = false;
  double _speed = 1;
  double get progress => _spring.value;
  bool get needsFrame => !_spring.settled;

  void update(FMComponentState state, FMParameters parameters) {
    _speed = parameters.animationSpeed.isFinite
        ? parameters.animationSpeed.clamp(0.1, 4.0).toDouble() : 1;
    final intensity = parameters.motionIntensity.isFinite
        ? parameters.motionIntensity.clamp(0.0, 1.0).toDouble() : 1.0;
    final target = state.enabled && state.pressed ? intensity : 0.0;
    if (!parameters.reducedMotion && state.enabled && target == 0 &&
        _spring.target > 0 && _spring.value < .65) {
      _releasePending = true;
    } else if (!_releasePending || target > 0 || !state.enabled || parameters.reducedMotion) {
      _releasePending = false;
      _spring.target = target;
    }
    if (parameters.reducedMotion || !state.enabled) _spring.snap(target);
  }

  void advance(double seconds, FMSpringParameters spring) {
    _spring.advance(seconds * _speed, mass: spring.mass,
      stiffness: spring.stiffness, damping: spring.damping);
    if (_releasePending && (_spring.value >= .65 || _spring.settled)) {
      _releasePending = false;
      _spring.target = 0;
    }
  }
}
