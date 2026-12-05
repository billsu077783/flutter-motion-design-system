# D03-A04 — Shared frame scheduling candidate

One scheduler owns one outstanding asynchronous one-shot frame request, multiplexing independent scalar controllers. The frame-source interface supports deterministic fake-clock tests; the Flutter adapter uses SchedulerBinding transient callbacks. No engine, component, Gallery, Glass, shader or legacy spring changes.

Scheduler-owned motions expose lifecycle commands and read-only samples. First frame after activation/resume establishes a per-motion timestamp baseline; running retargets use the last sampled frame as their origin. A backward source-clock jump rebases without advancing negative time. Completion, pause, cancellation, detach and disposal stop idle frame requests. Explicit suspension resets baselines for all motions, excluding suspended time. Callers must forward app visibility/lifecycle suspension where required; automatic widget/app lifecycle integration is not included. The aggregate onFrame callback runs once after sampling, including terminal updates, and may issue motion commands. Synchronous command changes can be read immediately; they do not fire onFrame.

Candidate tests cover shared requests, independent origins, pause/resume, suspension, retargeting, timestamp reset, lifecycle cleanup, reentrant commands and Flutter adapter timing. Exact candidate preflight and formal PR CI are required before task acceptance. Reduced-motion policy remains A05; Motion Lab and profiling remain A06.

A04 engineering acceptance: exact SHA e15ab9dba94311dc133c37bbe34d76cc80ee466b passed preflight 47538038764, PR Validation 47538820470 and Pages Assembly 47538820465. No standalone visual gate; visual module acceptance remains A06.
