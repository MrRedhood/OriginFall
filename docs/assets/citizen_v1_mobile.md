# OriginFall V1: bounded human citizen visuals

Scope: the selected V1 core roster **26 existing human primary IDs** (all adult, elder, adolescent, child, young-child and infant groups; both sexes and all five original founder bindings). This is a derivative optimization, not 26 new primary IDs. The original 138 archetypes/primary registry, high-detail GLBs and editable Blender sources are retained, and the 112 non-core visuals are not claimed V1-optimized.

## Geometry and presentation

- Blender 4.3.2 collapse-decimates original GLTF-space mesh geometry with skin vertex groups and per-corner UV topology. Original source GLBs are verified against the original checked registry and are never edited. Original skeleton node transforms, joint order, inverse bind matrices, animation sampler data/channel identity, material slots and image buffers survive the derived GLB compaction. Original meshes use their existing stable visual IDs.
- A modest **garment and hairstyle** silhouette direction differentiates human adult/child variants. Masculine variants retain practical short straight tunics; feminine variants have varied longer/flared wrap-tunic hems and slightly longer rear/side bob silhouettes where the original hair is separately tagged. No child anatomy is sexualized; infant swaddles, core anatomy, rig, original founder identity, coloring and authored clothing coverage are retained. The art remains deliberately low-poly strategy-scale, not photoreal close-up.
- R0 strict cap 2,200; R1 cap 650; R2 cap 150. R1 already met the budget, so its indices, UVs, skin influences, materials and triangle count remain exact; only selected clothed/hair vertices in female non-infant variants receive the explicit silhouette morph. All R2 nodes are skinned valid source derivatives but runtime crowd presentation copies one immutable static mesh per visual family/material set, with no active individual animation player or bone channels in the copied static render mesh. R2 is intentionally coarse and not for close inspection.
- V1 settler_view.enable_v1() activates the alternate registry explicitly. Legacy modes retain the existing default full registry and rendering behavior. The V1 settler view for supplied residents uses max four R0 close actors at zoom <=55 m, remaining R1 at normal zoom, and static MultiMesh crowd within 480 m at mid zoom. Crowd batches keyed by GLB+mesh+128 m sector reuse actual imported materials; bound reusable mesh cache to sixteen. When the camera is outside the local resident view, render nodes are evicted and the optional count marker does not create inhabitants. V1 runtime metrics report actual individual/crowd triangles, instances and bucket counts. A model switch never changes simulation, inventory or identity.

## Measured local results

| Metric | 26 source humans | 26 V1 humans |
|---|---:|---:|
| R0 mean triangles | 7,922.3077 | 2,099.5769 |
| R0 maximum triangles | 9,084 | 2,100 |
| R1 mean triangles | 496.3077 | 496.3077 |
| R1 max triangles | 500 | 500 |
| R2 mean / max triangles | unavailable | 139.9231 / 140 |
| All 26 GLB container bytes | 15,433,444 | 9,727,384 |
| R0/R1/R2 max absolute bounds-extrema drift | reference | 10.54 / 9.55 / 13.16 mm |

Selected-model R0 mean decreases 73.5%; derivative pack container bytes decrease 37.0%, despite three rather than two tiers. This is **not** a physical-device VRAM, APK-size or FPS measurement. 107 embedded images (76 at 128², 16 at 256², 15 at 512²) total 4,007,831 image bytes; all meet standard 512² cap before any later APK compression stage.

Local Godot 4.8.0 Compatibility **headless** component verification:
- all 78 V1 mesh tiers imported and extracted, **180,819 successful assertions**, 96 real authored clip samples, 127,327 sampled CPU skin vertex transforms; strict binary validation independently checked every vertex skin weight and triangle, all three tiers of all 26 models.
- Fixture with explicitly supplied 30 test identities (no actual gameplay population creation): zoom 38 uses 30 individual actors, four R0 + 26 R1, 21,399 actual visible triangles. Actual supplied identities at zoom 420 use 30 MultiMesh R2 instances, 4,200 visible triangles, 18 mesh-sector buckets, six cached actual imported meshes and zero individual actors. Actual origin-anchor rebase, eight repeated pan out/back sweeps, arrival gait and R2→R1 restoration all passed. No GPU draw-call inference is represented as measured FPS.
- Legacy regression suites on the complete unchanged 138-model registry: 2,572 visual import assertions (276 imported tiers), 322 render-budget, 21 active render-budget, 344 early-life, 6,216 animation-cycle assertions, total **9,475**, zero failures.
- Actual Blender Eevee PBR R0 and Workbench R2 geometry lineup samples inspected. R2 is only a coarse far-distance silhouette, not suitable for close-up. [R0 PBR visual evidence](../../assets/qa/citizens/v1_lowpoly/citizen_v1_R0_pbr_lineup.jpg), [R2 geometry evidence](../../assets/qa/citizens/v1_lowpoly/citizen_v1_R2_geometry_lineup.jpg).

The complete V1 gameplay/virtual-world integration and physical API24/3 GB Android performance are separate verification tasks. These focused component tests do not certify physical mobile FPS.

## Generate and verify without duplicate source assets

The expected metadata and geometry overlay record exact SHA-256 and lengths. Derived GLBs can be generated into an isolated output directory rather than committed as another large source copy. **Do not delete or overwrite the original GLBs or Blender masters.**

Pin official Blender Linux x64 4.3.2 (build hash 32f5fdce0a0a). Download https://download.blender.org/release/Blender4.3/blender-4.3.2-linux-x64.tar.xz, SHA256 4da1c956673c0485e63054e563ee69198cc8f80d8157dd7592dffc8a6a5592e6 from Blender's official checksum file. Run from repository checkout (including original 26 checked GLB packs):

    blender -b -t 1 --python-exit-code 1 --python assets/authoring/citizens/v1_lowpoly/build.py -- --repo-root "$REPO" --output "$GEOMETRY" --check-expected
    python assets/authoring/citizens/v1_lowpoly/verify.py --repo-root "$REPO" --geometry-root "$GEOMETRY" --check-expected
    python world_generation/tools/stage_citizen_assets.py --repo-root "$GEOMETRY" --project "$GODOT_PROJECT" --registry "$GEOMETRY/world_generation/game/data/citizen_visual_registry_v1.json"

The derivative builder preserves original path structure under $GEOMETRY/assets/runtime/citizens/v1/, never writes to canonical assets when using isolated --output. Its full metadata check fails on any regenerated digest drift instead of silently accepting changed geometry. Full same-build rerun reproduced all 26 hashes. Separate isolated official Blender distribution rerun also reproduced **all 26 packages byte-for-byte** with the installed distribution 4.3.2 build and exact expected registry/report/overlay. The focused character CI has a mandatory generation fallback with official checksum pin, strict binary check and actual Godot imported-tier/crowd tests; the latest remote CI execution must be checked separately.

- [Expected V1 registry](../../world_generation/game/data/citizen_visual_registry_v1.json).
- [Geometry overlay](../../world_generation/game/data/v1_citizen_geometry_overlay.json).
- [Exact authoring output report](citizen_v1_lod_report.json).
- [Independent binary validation](citizen_v1_lod_validation.json).
- [Runtime assertions](../../world_generation/verification/v1/citizen_import_qa.log).
- [Official rebuild log](../../world_generation/verification/v1/citizen_official_rebuild.log).

## Phase 2 acceptance re-audit (2026-12-30)

Rebuilt here from exact source revision `fdfe0c787ba11ee308ce8ae4fc262ff9536d3c87`: official Blender 4.3.2 regenerated all 26 derivative containers byte-for-byte, strict binary verification checked all 78 tiers, and Godot 4.8 Compatibility headless reran **180,819 assertions, zero failures**, 96 authored motion clips and 127,327 actual CPU skin vertex samples.

The coverage audit inspected the actual counted GLB primitives, not just the triangle numbers in both registries. It hashes every distinct original and derivative container and checks node identity, index counts, triangle area, skin weights and UV data. For the currently approved **26 V1 human archetypes**, all 78 tiers fall inside the user's Phase 2 ranges, R0 1500–2200, R1 400–600, R2 120–250. The previously stricter production R2 maximum of 150 is unchanged.

| Actual GLB scope | R0 min / max / mean | R1 min / max / mean | R2 min / max / mean |
|---|---:|---:|---:|
| 138 original archetypes (73 packs; 73,903,048 B) | 4262 / 9158 / 8263.22 | 476 / 731 / 597.45 | not present |
| 112 non-V1 originals | 7330 / 9158 / 8342.36 | 500 / 731 / 620.93 | not present |
| 26 checked V1 derivatives (26 packs; 9,727,384 B) | 2099 / 2100 / 2099.58 | 476 / 500 / 496.31 | 139 / 140 / 139.92 |

All 138 original R0 entries exceed the Phase 2 maximum; 56 original R1 entries exceed 600 and none of the original 138 have R2. The 112 non-V1 originals remain absent from the approved V1 city-renderer roster, but are retained for legacy/integrated use; the integrated Android staging script still includes the full original registry. Its existence does **not** certify those 112 as optimized or guarantee their Android residency. All checked V1 primitive quality counts (degenerate triangles, invalid weights, invalid/missing UVs) were zero. The original legacy audit also found zero invalid primitive data; 40 intentionally static legacy R1 archetypes have no skeleton. No originals were deleted or replaced.

Rerun after the generation step above, with source packs present:

    python world_generation/tools/audit_citizen_lod_coverage.py --repo-root "$REPO" --geometry-root "$GEOMETRY" --source-commit "$(git -C "$REPO" rev-parse HEAD)" --report citizen-lod-coverage.json

The audit fails for V1 missing tiers, out-of-range geometry, bad skin/UV/triangle data, registry drift or missing/hash-mismatched source packs. Legacy outliers are surfaced separately, not masked. The compact [Phase 2 metrics report](citizen_lod_phase2_20261230.json) preserves every verified citizen triangle count and the host QA metrics. The focused character-model workflow now uploads the full generated report. Physical Android PSS, GPU memory, FPS and thermal behavior remain unverified.
