# M1-05 acceptance review

Baseline: 9f1234d65121eb958023aa66b00eddc8a961017b. PR Validation and Pages Assembly both completed successfully for this baseline. This review is source-based; new tests in this commit await CI.

| Contract | Evidence | Scope / outstanding |
|---|---|---|
| R01 | engine_contract_test, runtime_test, engine_binding_test | independent selection and scope |
| R02 | engine_domain_test conflicting registration and direct switch rejection | generic strong edges; actual Button→Input morph deferred to M3 |
| R03 | identity checks in graph, registry capability validation | backend/context compatibility deferred to operation implementation |
| R04 | transitive split, stable endpoint tests; new hyperedge/cycle test | graph instance scopes identity; no per-frame traversal |
| R05 | resolver, binding and scope tests | member declarations centrally supplied; no automatic runtime creation |
| R06 | conflict rejection, ownership merge rejection, transaction invalidation; new disposal/remount test | topology changes synchronous; operation locks deferred |
| Section 8 | atomic publication, rollback, state transfer, latest request, initialization coalescing | cleanup error injection and full operation scheduling not yet verified |

## Acceptance boundary

M1 minimal graph and switch entry points are implemented. T01–T09 have relevant unit/widget coverage, with T02 represented by generic strong relations rather than actual morph. T10 switch concurrency covered, operation locks deferred. T11–T14 and T17–T19 operation-specific cases deferred to M3–M5. T15 resource tests exist but cleanup exception coverage remains incomplete. T16 stable endpoint remount covered; virtualization integration remains future work. T20 actual device and golden validation remain outstanding.

Two graph registration paths (runtime and stable endpoints) coexist; retain for compatibility during M1, prefer stable endpoints for new integrations. No new public operation API introduced. M1-05 minimum acceptance is conditional on new CI and does not imply full contract compliance. M1-06 should demonstrate independent selection and domain coordination in Gallery using clearly labeled test engines if only Glass production engine exists. No cross-engine morph.
