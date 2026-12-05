# M2-02 scene sampling candidate

Gallery defaults to isolated live backdrop capture after paint; nonbaseline background uses cover rather than stretch. Capture uses viewport-scaled blur, rejects stale viewport results and retries when geometry changes. Logical crop bounds validated before capture; pixel ratio and crop dimensions tested. Shader unchanged.

Acceptance: verify baseline appearance, wide/square/tall presets, live backdrop indicator, manual refresh, theme switch and rapid resize. Compare refraction with visible background. This is centered viewport sampling, not arbitrary transformed scene mapping or multi-component resource sharing. Native performance and visual acceptance pending.

User manual acceptance: normal on v0.3.0+5.
