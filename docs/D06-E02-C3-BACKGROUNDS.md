# D06-E02-C3 — Background comparison lab

User reviewed C/C2 deployed screenshots, confirms C2 improves liquid feel; requested pause on material changes and compare multiple backgrounds. C2 exact SHA 4a1cd4df8601ac33b0ec3de51b7874610b4e4390 passed full preflight 47590861055, formal CI 47592042887 and Pages 47592042885. Keep C and C2 shaders, presets, uniform ABI, geometry, tuning defaults unchanged. Do not interpret feedback as final Liquid engine acceptance.

Eleven mutually exclusive background scenes: original gray studio, dark studio, grid, dark grid; pure white, pure black, large text, small text, checkerboard, vivid gradient, colorful geometric artwork. All textures are actual opaque 640x400 Flutter Canvas images sampled by both shaders, not HTML or overlay. Artwork is procedural illustration, not a photo; no external image dependency. Same selected scene for C/C2 and optional A/B, selection does not reset geometry or material, Reset restores original studio. Scene controls appear before live surfaces. Generate once per page and release all image handles on exit or incomplete initialization. Eleven 640x400 RGBA textures are about 10.7 MiB of uncompressed pixel data, not measured GPU memory.

Tests verify solid colors, opacity, distinct nonuniform backgrounds, both routes sample matching exterior, checkerboard reacts to refraction. Existing C/C2 tests retained. No shader edits, material tuning, photo import, full physical optics or native certification. Manual check all backgrounds for Water/Gel/Amber, compare C/C2 edge highlights, text distortion, vivid-color transmission, white/black contrast, switching without changing settings and reset. Candidate preflight, formal CI/Pages and visual review pending.

Project reporting preference: FMDS development replies end with three-line status (PR4, PR6, PR7), including preview, formal CI/build, candidate preflight and deployment links when available; distinguish current candidate from deployed revision.


User confirmed multi-background acceptance and instructed provisional C2 freeze for subsequent engineering. C3 accepted. Defer material refinement; E03 begins. See D06-E03-01-ADAPTER.md.
