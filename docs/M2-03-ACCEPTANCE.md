# M2-03 motion/material separation candidate

Extract Glass interaction policy and legacy spring into FMGlassMotion. Renderer delegates state updates, frame advancement and progress; optics and scene ownership remain unchanged. No shader or solver changes. Motion D03 integration is deferred until its public contract is accepted. Verify press, short tap, release, disabled and reduced-motion behavior against v0.3.0+5. Candidate CI and manual acceptance pending.
