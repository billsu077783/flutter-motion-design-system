# M2-04-F01 — transient theme transition texture alignment

User clarified the artifact appears only for an instant while switching light/dark in Square and Tall; manual refresh is not relevant. Prior load immediately changed theme and temporarily assigned full 1024x640 source to Shader while RawImage used centered BoxFit.cover. This is a confirmed mismatch and plausible cause of the reported transient; no browser reproduction yet.

Keep previous displayed theme until next full background, aligned sharp scene, matching blurred scene and environment are ready. Use identical centered cover source rectangle for sampling (Square 640x640, Tall 512x640). Commit theme and scene resources synchronously before the next frame; retain full original background for RawImage. Geometry ratio controls disabled during load to avoid stale ratio; existing live capture continues after commit. Dispose temporary handles. No optical shader or production package changes. Crop geometry tests cover baseline, square, tall and wide; actual transient appearance still requires manual/browser verification. Check repeated theme transitions at all viewport ratios, with auto backdrop on/off, High/Medium/Low, no residue. Candidate CI and visual acceptance pending. M2-05 blocked until M2-04 accepted.


M2-04/F01 acceptance: exact SHA c11aaa4e1caf394c20a1054f6ffe9fd239290106 passed full preflight 47586261174, PR Validation 47586582533 and was deployed through successful shared Pages run 47586736329 (assembly log checked the exact SHA). User confirmed repair effect passed. M2-04 accepted; M2-05 may proceed.
