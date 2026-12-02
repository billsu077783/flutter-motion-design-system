# FMDS

Flutter Motion Design System core package, version 0.2.0 (foundation preview). Import `package:fmds/fmds.dart`. Gallery and experimental resources are outside this package.

## Ownership and integration

- The host initializes and owns the shared FMEngine. Each FMComponentRuntime owns one renderer and optional ticker, not the engine.
- Supply an initialized engine to the runtime and a bounded layout to FMButton. Dispose the runtime after its widget is removed; dispose shared engines after their runtimes.
- FMComponentSurface paints below foreground content. Glass requires host-provided scene textures; it does not automatically sample arbitrary Flutter content.
- Use FMEngineScope and FMEngineBinding for independent selection. Strong relations use FMEngineDomainGraph and stable endpoints; switch the entire domain rather than individual members.
- FMParameters is the shared parameter contract. Engine-specific parameters belong to typed engine configuration. Quality and platform fallback policies are not yet fully implemented.

## Status

FMButton and Glass baseline are implemented. Other component kinds and engines are planned. Web release and automated tests are exercised in CI; native device compatibility, full visual regression and production performance remain to be validated. See repository docs/M1-07-ACCEPTANCE.md for evidence and limits.
