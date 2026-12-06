# D03-A02 trajectory candidate

Analytic scalar spring for under-, critical- and over-damping, deterministic elapsed-time sampling, signed velocity, linear and smoothstep finite-duration curves. Spring completion is an instantaneous tolerance check, not a latched lifecycle state; A03/A04 own interruption and lifecycle. No change to legacy FMSpring or Glass. Tests cover initial conditions, numerical derivative, convergence and curve endpoints. Extreme coefficient ranges and additional curves require further validation. Candidate CI pending.
