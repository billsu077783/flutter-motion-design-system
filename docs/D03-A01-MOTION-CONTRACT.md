# D03-A01 — Time and physics contract

Candidate scope: explicit elapsed Duration, monotonic clock, finite scalar samples with signed velocity in value units/second, validated mass/stiffness/damping, and a pure trajectory interface. No wall clock, ticker, renderer, engine or component dependencies. Trajectories must reject negative elapsed time and sample initial conditions at zero; concrete solver conformance belongs to A02. Clock rejects negative deltas without mutation; reset starts a new timeline. Completion is trajectory-specific and must not mutate sampling state.

A02 implements spring and curve trajectories; A03 interruption/retargeting; A04 scheduling; A05 reduced motion; A06 Motion Lab and profiling. Legacy FMSpring and Glass remain unchanged. This is a proposed additive contract pending candidate CI; no claim of solver, frame scheduling or visual acceptance.
