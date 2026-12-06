# D03-A05 — Motion policy candidate

Adds validated immutable FMMotionPolicy: speed [0.1,4] scales scheduler elapsed time with fractional microsecond carry per motion; intensity [0,1] applies only to explicitly requested decorative offsets (not semantic endpoints). Default policy preserves A04 behavior. Changes take effect from the last sampled frame: position and solver-time velocity stay continuous, while wall-clock speed changes intentionally. Policy changes do not reset running trajectories.

Reduced motion completes running and paused motions at the original semantic target with zero velocity and completed status; subsequent commands validate normally then complete synchronously. Idle/cancelled motions remain unchanged. Turning reduced motion off does not replay old trajectories. Explicit suspend/resume remains separate. Platform preference helper ORs disableAnimations with local preference; hosts must forward their current preference, and read synchronous command/policy changes immediately (onFrame remains frame-only). Automatic application/widget preference observation and component integration are deferred. No Glass, renderer, shader or Gallery changes.

Tests cover validation, preference precedence, speed continuity, fractional time, reduced-motion transition, paused and suspended motion, semantic targets, invalid commands and disposal. Candidate preflight and PR CI pending. A06 adds Motion Lab, visual verification and profiling.


A05 engineering acceptance: exact candidate 0480403 passed preflight 47539528441, PR Validation 47583924578 and Pages Assembly 47583924591. A06 begins after this gate.
