# M2-05 — Shared scene snapshot ownership candidate

M2-04/F01 user visual acceptance confirmed. Preserve v0.4.11 shader and optical coefficients.

Existing ui.Image.clone already shares image backing; do not claim prior per-renderer GPU copies. New FMSceneTextures.retain provides independent idempotent leases over one immutable scene/soft/environment handle bundle. Constructor still clones caller-owned handles; getters return borrowed images, not separately disposable handles. Releasing one lease cannot invalidate others; last lease disposes the three handles. Disposed leases reject access/retain. No global unbounded cache. Only share identical, aligned scene snapshots; distinct viewport/crop, blur or background revisions must remain separate. FMGlassRenderer.setSceneTextures retains before replacing and keeps independent shader, theme and motion state. Legacy setScene remains compatible. Detach/dispose releases only the renderer lease. Failed retention leaves previous snapshot intact. Gallery uses shared binding and reuses the unchanged studio environment across theme changes. No shader ABI, optical defaults, interaction or theme publication timing changes.

Tests cover sharing identity, owner disposal before consumers, idempotence, disposed lease rejection, replacement isolation, multiple renderers, repeated rebinding, per-renderer theme independence and exact legacy/shared pixel parity. No local SDK execution or quantitative GPU memory/performance claim; preflight, formal CI and visual smoke required. Manual check Button theme switching in Square/Tall, geometry, blur/roughness, refresh, quality, navigation away and reentry. M2-06 visual regression follows acceptance. Native memory/performance profiling and multi-viewport capture pooling deferred; no speculative global deduplication.


User confirmed M2-05 visual acceptance. M2-06 follows.
