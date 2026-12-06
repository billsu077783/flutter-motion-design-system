# D03-A06-F02 — Press feedback, spring boundary and icon fixes

User reported missing Button Spring feedback, a pause at the frame boundary before rebound, and failed icon rendering. A06-F01 is not visually accepted.

Root causes in Gallery code: pointer/tap down and release can retarget to zero before any nonzero sample; segmented indicator and diagnostic lanes hard-clamp position at semantic bounds while the physical spring continues overshooting. Toggle also hard-clamps at a smaller outer bound. Gallery pubspec omits uses-material-design although the preview uses Material Icons. The missing font declaration is a confirmed configuration defect, not a browser reproduction of every failed icon.

Fix in Gallery only: immediate pointer-down starts compression; quick release queues until a visible compression sample has painted, then retargets to zero from existing position and signed velocity. Long holds release immediately, cancellation releases, reduced motion bypasses the queued animation. New continuous bounded elastic presentation mapping is identity inside semantic endpoints and smoothly limits extra travel, preserving overshoot without hard-clamp plateaus. Reserve headroom around segmented indicator, toggle and diagnostic lanes. Card and panel use bounded overshoot for appropriate geometry, while opacity and nonnegative reveal height retain valid domains. No solver, scheduler, policy, Glass or Liquid source changes. Enable Material icon font bundling in Gallery.

Tests: quick tap compresses and rebounds, segment overshoot varies over frames and settles, elastic mapping, existing toggle/segment tests. Manual: quick tap/hold/cancel/repeated taps, Spring vs Curve, rapid reversals at both endpoints for toggle/segment and diagnostics, card/panel, reduced motion, mobile scroll and icons. Preflight, formal CI, Pages and visual acceptance pending. No measured native performance claims.


User confirmed all three fixes accepted at 9a6e3bd. See D03-A06-ACCEPTANCE.md.
