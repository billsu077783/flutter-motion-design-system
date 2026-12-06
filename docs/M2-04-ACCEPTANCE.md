# M2-04 quality and fallback candidate

High preserves frozen v0.4.11 shader and existing optical coefficients. Medium uses the same shader with zero dispersion/refractionDetail and reduced environment contribution: visual simplification only, no claimed GPU speedup. Low draws a texture-free rounded surface with the same centered layout and legacy press progress. Missing scene or failed shader initialization also uses the fallback; strict engine initialization is opt-in via allowShaderFallback=false. Shader error is exposed; subsequent initialize can retry, and new renderers can use the recovered shader. Existing renderer with no shader requires recreation. Scene arrival restores high/medium automatically without replacing a renderer. Fallback is not physically equivalent to optical glass. No automatic device tier selection, native profiling, capture budget or resource-sharing changes; these require later validation. Gallery exposes explicit tier control. Verify high pixel parity, switch high/medium/low and back, press/release, theme, disabled, reduced motion and geometry. Tests cover fallback and strict mode. Candidate CI and manual acceptance pending.


User observed transient background residue while switching light/dark in Square/Tall. M2-04 acceptance blocked pending F01. See M2-04-F01-THEME.md.


M2-04/F01 acceptance: exact SHA c11aaa4e1caf394c20a1054f6ffe9fd239290106 passed full preflight 47586261174, PR Validation 47586582533 and was deployed through successful shared Pages run 47586736329 (assembly log checked the exact SHA). User confirmed repair effect passed. M2-04 accepted; M2-05 may proceed.
