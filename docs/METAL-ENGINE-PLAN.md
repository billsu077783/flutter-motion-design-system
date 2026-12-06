# Metal Engine — independent development line

User requested Metal as the third active line after Motion PR6 merged into main 0717d79c1f92a5ceacdfa4b7066167faa328f9cc. Glass PR4 and Liquid PR7 remain independent. Metal here means a material rendering engine, not Apple's Metal graphics API. Target Flutter Web/iOS/Android without changing Flutter Engine. Main is the base; do not import unmerged Glass or Liquid changes. Motion is available from main.

## Stage plan
- E01: live optical feasibility and comparative lab (this candidate). Isotropic polished A and directional brushed B, Chrome/Titanium/Gold illustrative presets, sphere/rounded bar, studio/white/black/vivid backdrops, roughness/brushing angle/intensity/light rotation. Shared shader, geometry and studio; conductor Fresnel approximation, directional micro-normal perturbation and procedural reflections. Actual Flutter FragmentShader, no baked screenshots. Not a calibrated BRDF, measured spectral alloy model, true environment capture or renderer certification.
- E02: material model and accepted optical reference. Review chrome/mirror, brushed, satin and colored metal, highlights, contrast and multiple geometries; freeze a baseline only after user visual acceptance.
- E03: package engine adapter, local geometry/alpha, runtime state preservation, fallback, resource ownership, real FMButton and switching. Retain reference/adapter comparison; use public engine contract.
- E04: common Motion integration, state/press/hover responses and continuous interruption.
- E05: relationship contracts (morph, migrate, compose, overlay, portal, transit), same-engine morph.
- E06: quality tiers, native/platform validation and measured performance.
- E07: module acceptance and merge readiness.

Submit whole stages; candidate exact SHA full preflight then open/promote PR, formal CI/Pages and real visual acceptance before the next stage. E01 adds only gallery shader, lab, navigation, manifest and test. No core changes, no material freeze yet, no local Flutter execution. Compare A/B at same controls, grain zero parity, reflected highlight movement with studio angle, no background transmission, repeatability and no page lifecycle error. Metal and Motion entries preserved on this branch; future merge must reconcile navigation and manifest additions with PR4/PR7.


E01-F01: user reviewed E01 mobile screenshots and found bright metal insufficient and matte missing. Remain in E01, no baseline freeze. Separate shader with true spherical normals for sphere, nine-sample angular reflection filter plus broad high-roughness studio approximation, stronger separately adjustable key/fill/ambient and luminance shoulder. Independent finish roughness presets polished .08, brushed .26, satin .78, shared metal/background. Manual EV, reflection gain, key/fill/ambient, contrast, light size, grain, anisotropy, rotations. Focus preview immediately above primary controls; optional original A/B at original defaults, unchanged shader. No core changes, not calibrated BRDF, performance and visual acceptance pending. Regression tests compare finishes, exposure, zero anisotropy, opacity, reflection zero, repeatability. Gallery 0.2.1+50.
