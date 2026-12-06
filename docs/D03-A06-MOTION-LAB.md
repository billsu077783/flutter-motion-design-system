# D03-A06 — Motion Lab and module validation candidate

A05 exact SHA 04804038c4986909b25815b289255165762f3622 passed preflight 47539528441, PR Validation 47583924578 and Pages Assembly 47583924591. Engineering acceptance; no standalone visual gate.

New independent Gallery Motion Lab exercises public FMMotionScheduler and FMMotionPolicy directly, not legacy Glass spring. Three independently timed tracks share one outstanding frame callback; spring/curve, repeated retarget, parallel start, pause/resume, cancel/reset. Live position/solver-time signed velocity and status, rolling fixed-scale trace, speed/intensity, local reduced motion and MediaQuery platform preference, lifecycle suspension. Frame callback interval/rate and engine-reported app-wide build/raster durations are diagnostics, not GPU FPS or native benchmark. Timing may be absent. No Glass/Liquid changes, production component integration or native profiling claims.

Manual acceptance: navigate Validation labs > Motion Lab; both trajectories; repeated retarget while running (position/solver velocity continuity); three tracks finish independently; pause/resume without jumps; cancel/reset; speed changes, intensity only decorative offset, reduced motion completes running and paused semantic targets and doesn't replay, platform preference wins; frame request stops at idle; navigate away during motion and reopen without errors. Compare on phone and desktop; verify no overflow. Automated widget navigation, scheduler controls and platform preference tests. Candidate CI and user visual acceptance pending; native profile and production integration remain distinct future work.


A06 formal CI 47586736362 and Pages 47586736329 passed. User rejected visual coverage: numerical tracks are not enough to assess component motion. A06-F01 adds real interactive component previews; do not mark A06 accepted.


A06-F02 user visual acceptance confirmed. See D03-A06-ACCEPTANCE.md.
