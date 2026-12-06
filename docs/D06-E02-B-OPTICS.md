# D06-E02-B — Live liquid optics route comparison

User requested actual Gallery rendering, not generated pictures. References: clear water droplets, blue thick gel, amber viscous liquid; target strong curved specular reflections, continuous rounded edges, real background distortion and thickness-dependent transmission. Prior E02 geometry/parameter baseline remains available; optical acceptance not granted. New lab is independent of Glass and Motion; no production adapter yet.

A: SDF-derived rounded height field, 3D normal, single-interface screen-space refraction. B: same normal field, approximate entry/planar exit refraction with air gap and increased optical path; not full volume ray tracing. Both use real Canvas-generated studio/grid texture, dielectric Fresnel, analytic reflected studio softboxes, roughness-controlled highlight, Beer-Lambert-style absorption. Three material presets are distinct from algorithm selection: Water, Gel, Amber. All controls shared between simultaneous A/B render surfaces. No image-generation assets. No bubbles, true internal multiple reflections, caustics, fluid dynamics, physical performance claims or platform parity yet. A/B are first optical experiments, not frozen baseline. Need visual selection and tuning toward references before E03. Tests assert route difference, refraction and reflection toggle response, opaque composite and repeatability.

Gallery: Render engines > Liquid > Open live Liquid Optics / A-B comparison. Verify both routes in studio and grid scenes, all presets, shape merge/separate, both themes, zero refraction and reflection toggles, and continuous high/low parameter transitions. Candidate CI and visual acceptance pending.


User visual feedback after B deployment: B preferred over A, but both fall short of clear water, blue gel and amber target. Preserve A/B shader unchanged; proceed to E02-C, not optical acceptance.
