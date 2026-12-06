# M1 foundation acceptance

Evidence baseline: 102457cf787e9d6479357262a0e26bb3528f2979. PR Validation run 46626025679: package analysis clean, 45 package tests passed, gallery analysis clean, 8 gallery tests passed, Web release built, import boundaries and package source contents passed. Gallery deployed baseline 4942aa7 (run 46624999701). M1-05 manual acceptance explicitly confirmed by user on 2026-12-01.

| Workstream | Evidence / disposition |
|---|---|
| M1-01 | Engine interface, manifest, registry, parameters, scope; contract tests |
| M1-02 | Runtime lifecycle, ticker, replacement and cancellation; runtime tests |
| M1-03 | Glass adapter, material, geometry, shader pixel tests; frozen optical baseline v0.4.11 |
| M1-04 | FMButton tap/release test and Gallery; keyboard/disabled regression added in this commit, pending CI |
| M1-05 | Accepted minimum relation scope; see M1-05-ACCEPTANCE.md |
| M1-06 | Catalog mobile/desktop navigation tests passed; final visual review not explicitly confirmed |
| M1-07 | Pending new CI and final user review |

## Limits and follow-up

Only FMButton is a production component implementation at this stage; manifest kinds are not evidence of implemented widgets. Glass is the only production-intended engine. Probe engines are gallery-only. Host owns runtime and engine lifetime and initializes engine before constructing runtime. Renderer state transfer covers FMComponentState and FMParameters, not arbitrary animation phase. FMComponentSurface uses host layout, not runtime.measure as a layout protocol. Public quality parameter is not yet a verified backend quality policy. No native iOS/Android build or device profiling evidence; no full golden baseline or accessibility audit. Package source boundary checks are not a pub publish dry run. Cleanup exception injection remains incomplete. These are explicit follow-up items, not passed gates. M2 should focus on production Glass geometry, scene sampling, quality/fallback and visual/device validation. M3 owns operation scheduling and morph/navigation. No merge without user approval.

## Closure
User authorized merge on 2026-12-02. PR #3 merged at d2cb0fd1bfcfa436e5d6f198d216a10cb6ec4fd2. Final PR validation 46629622449 succeeded. Foundation scope accepted; native and production validation remain deferred.
