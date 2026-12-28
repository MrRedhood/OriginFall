# Independent vegetation: unchanged uniform update deduplication

This render-only change retains the existing authored wind shader, textures, geometry, LOD tiers, deterministic plant phase, phenology, fall/harvest visuals and independent ecology. It adds no shader uniforms, world samples, asset bytes, simulation work or persistent state. The common weather values (wind direction/speed and motion-enabled flag) are compared once per active update. New motion meshes and individual overrides are dirty until their exact shared values have been applied. Explicit single-mesh updates preserve the pre-existing full update behavior; a differing override never survives the next common weather update.

The weak live-mesh registry retains a parallel weak index of its own checked shader materials. The stable hot path avoids repeated surface/material lookup and sets only `visual_seconds` on every actual material every frame, even when the biological simulation is paused. Shared weather changes update their relevant fields and season logic remains unchanged. New mesh registration (including LOD preparation) marks its weather dirty; release pruning removes material and dirty indexes at the same time as the weak mesh entry. No additional strong asset/texture references, no global population scans, no gameplay authority changes.

## Measured justification

Real reference independent world 20261227, 25 chunks, 1,408 visible natural instances. 500 alternating calls in the same host Godot process compare the original pre-change implementation against the new path using independent shader material owners cloned from the actual live imported meshes. Exact final shader uniform values match. First per-mesh receipt design was slower and **rejected**; the committed design uses one shared state + weak material index.

| Effective quality | Actual active motion meshes | Actual shader surfaces | Stable uniform writes omitted/frame | Original → new p50 (µs) | Original → new p95 (µs) |
|---|---:|---:|---:|---:|---:|
| Performance | 7 | 13 | 39 | 14 → 8 | 35 → 25 |
| Balanced | 7 | 13 | 39 | 15 → 8 | 91 → 33 |
| Detail | 14 | 26 | 78 | 32 → 17 | 839 → 142 |

These are isolated host CPU update costs, about 43–47% less median for this small stage. Absolute saving is modest and p95 is host scheduling-sensitive. Actual physical Android driver CPU/GPU cost, sustained FPS and thermal behavior are not measured. Geometry and actual draw calls do not change.

Actual host Godot 4.8 GLES 3.2 Mesa llvmpipe imports the original apple `PLT-000001_R1` mesh and renders the old/new material update paths at four identical explicit time samples (0, .31, .73, 1.7 s). All four old/new image byte comparisons are exact; the different-time images visibly differ, proving actual wind pose animation continues. No shader changes.

Dedicated actual-scene checks: 2,770/2,770 passing across individual override and shared reconciliation, paused clock continuity, season values, fresh mesh introduction, weak release, real Performance/Detail/Balanced toggles, pan and a genuinely different wooded geographic source with different sampled weather. All seven old-source motion meshes released once QA itself removed strong references, exact new-source shader weather valid, no stale dirty/index rows. Existing 10/10 motion weak registry, 2,431/2,431 flora LOD policy, 4,905/4,905 live LOD and 6,061/6,061 touch-pan chunk stream checks pass (16,177 counted assertions total), plus the checked 293 vegetation-profile and 164 actual seasonal-stage-mesh regressions. 

Paused start/quality/pan exact hashes remain ecology `e46378baa0839d9244cd923adb47e897837d0ff97fa307fd9ab27c8abc39d190`, plants `7088f0b98cdf690395d464acf9f5ed037bce60ae4dba53f9c3021e314088c230`, production `3badc82147a6e47a59d482e596b0c668c618459c0493abc544b97c7cf081a6aa`, atlas `a495de1cb6a71aa1693f0d309c26b17a6f2e4472134b00a0d354c43fc5097a39`. The authorized real source jump naturally materializes a different ecological area (ecology `38aae0434cc6968de650c54814677f40170caf8d25058fc09d70055b47adf9df`, plants `6c1d00b6cf047b121547d7c27b1e5491a91a1fe2c69d002ca81aad3129736d88`); production and atlas unchanged. No OriginAI or native-mode updates in this patch.
