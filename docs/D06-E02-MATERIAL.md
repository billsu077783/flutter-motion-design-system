# D06-E02 material model and reference presets

Gallery-only immutable material parameters: light/dark RGB presets, rim intensity [0,2], rim falloff [10,80], highlight [0,2], opacity [0,1]. Reference matches E01; Aqua, Satin, Amber are provisional artistic presets, not physical liquids. Geometry, theme and motion are separate. Opacity scales premultiplied coverage, not refraction or transmission.

E02 shader has 16 float slots: size(2), distance, blend, radius, dark, light RGB(3), dark RGB(3), rim, falloff, highlight, opacity. E01 shader and page remain unchanged. Gallery supports same-geometry reference comparison and reset. No package, Glass, Motion or engine adapter changes. Tests cover bounds, immutable copies, pixel parity in two themes and three separations (tolerance 2), color and opacity. Manual check all presets, controls, both themes, geometry, reference comparison and reset. Candidate CI and visual acceptance pending. E03 production adapter follows acceptance.


User requested further optical work before E03; keep E02 as comparison baseline, not optical acceptance. See D06-E02-B-OPTICS.md.
