/// Identity inside the semantic interval. Beyond an endpoint, reserve
/// bounded visual travel with a continuous first derivative, not a hard clamp.
/// This is a presentation mapping only; never feed it back into the solver.
double fmMotionElasticPosition(double value, double min, double max,
    double allowance) {
  if (value < min) {
    final delta=min-value;
    return min-allowance*delta/(allowance+delta);
  }
  if (value > max) {
    final delta=value-max;
    return max+allowance*delta/(allowance+delta);
  }
  return value;
}
