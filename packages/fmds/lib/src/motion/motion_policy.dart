/// Material-independent motion preferences. Semantic target values are never
/// scaled. Intensity applies only to explicitly requested decorative offsets.
class FMMotionPolicy {
  const FMMotionPolicy._(this.speed, this.intensity, this.reducedMotion);

  factory FMMotionPolicy({
    double speed = 1,
    double intensity = 1,
    bool reducedMotion = false,
  }) {
    if (!speed.isFinite || speed < .1 || speed > 4) {
      throw ArgumentError.value(speed, 'speed', 'Expected finite [0.1, 4]');
    }
    if (!intensity.isFinite || intensity < 0 || intensity > 1) {
      throw ArgumentError.value(intensity, 'intensity', 'Expected finite [0, 1]');
    }
    return FMMotionPolicy._(speed, intensity, reducedMotion);
  }

  static const standard = FMMotionPolicy._(1, 1, false);
  final double speed, intensity;
  final bool reducedMotion;

  /// Platform accessibility preferences take precedence over local preferences.
  FMMotionPolicy withPlatformPreference({required bool disableAnimations}) =>
      FMMotionPolicy(speed: speed, intensity: intensity,
        reducedMotion: reducedMotion || disableAnimations);

  double decorativeOffset(double offset) {
    if (!offset.isFinite) throw ArgumentError.value(offset, 'offset');
    return reducedMotion ? 0 : offset * intensity;
  }
}
