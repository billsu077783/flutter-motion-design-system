# M2-01 geometry acceptance candidate

Centered rounded rectangle geometry, bounded viewport, logical size and radius, fitted oversized dimensions, paint-local renderer configuration and rounded hit clipping. Gallery Button page Geometry Lab provides wide, baseline, square and tall viewports, width/height/radius controls and reset. Default optical baseline unchanged; shader unchanged.

Automated coverage: geometry round trips, rounded hit exclusion and resize, compact/tall/wide shader samples. Manual acceptance: verify presets, resize, corner limits, taps inside/outside, spring feedback and default baseline. Hit region is resting geometry, not animated silhouette (intentional stable target). Unbounded viewport yields empty widget; arbitrary paths, off-center scene mapping, live scene sampling and native device profiling are outside this task. Controlled scene texture is stretched in nonbaseline viewport presets; actual backdrop capture belongs to M2-02.

Status: accepted by user on v0.3.0+4; interaction normal, no visual regression reported.
