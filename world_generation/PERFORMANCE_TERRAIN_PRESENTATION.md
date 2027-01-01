# Narrow mobile Performance rendering pass

This change is presentation only: no asset file, terrain sample, natural source, citizen, economy, load-window, save format or placement rule is changed.

## Actual optimizations
- Existing 128m detailed chunk skirts exactly connect exposed fine/coarse boundaries. In Performance, a skirt is hidden only when all four adjacent detailed holders already exist. All exposed and partial-map boundary skirts remain; evicting a neighbor immediately restores its skirt before changing the coarse mask. Balanced/Detail retain the original skirt presentation. No terrain mesh is removed.
- Performance disables decorative vegetation wind vertex deformation. The vertex shader keeps per-instance canopy phase and evaluates expensive matrix inverse/determinant, trigonometry and deformation only when moving. Seasonal canopy, autumn colors, true vegetation state, tree falling transform, picking and natural source authority are retained. Balanced/Detail continue actual wind motion. The original explicit Motion.update_active_weather(..., enabled) path remains compatible; only explicit static clock-observation mode skips repeated unobservable time uniforms. Changed weather, new material, weak-reference cleanup and restoring animation still update correctly.

## Evidence: same seed and view

Godot 4.8, developer content tier, host headless (not GPU submissions), 1600×720, seed 20261230, zoom38, Performance. Actual menu startup, legal settlement and thirty unique actual visible residents. A/B measurement shows the exact same scene with only old unconditional skirt visibility vs new adjacency behavior. No changed owner snapshots.

| Resident render observations | Original | Updated |
|---|---:|---:|
| Detailed ground triangles | 12,800 | 12,800 |
| Skirt triangles | 3,200 | 2,048 |
| Visible skirt holders | 25 | 16 |
| Fine ground + skirt surface candidates | 50 | 41 |
| Whole scene resident visible mesh triangles | 255,113 | 253,961 |
| Whole scene visible mesh nodes | 592 | 583 |
| Actual resident identities | 30 | 30 |
| Individual+crowd art | 12+18 | 12+18 |

The terrain subset eliminates 1,152 triangles (7.2%) and 9 single-surface submission candidates (18%) from the detail ground+skirts. Whole scene triangle reduction is 0.45%; do not advertise this as a large FPS gain. Headless does not expose actual GPU draw calls or physical frame timings. Actual physical Android GPU performance remains unverified.

The isolated actual world terrain test passed **1,116/1,116** checks, including 680 exact shared fine edges, adjacency evict/return, old/new positive world clipped boundaries, full original Balanced/Detail behavior, and exact authored mesh shader response. Same 64 imported R1 apple mesh clones / 128 actual shader surfaces across alternating 800-event measurement sets: old static-time writes median 68µs, p95 866µs; new frozen clock median 23µs, p95 133µs. Host timing only on shared machine (not whole-frame or phone FPS). Adjacency scan median 10µs. No additional source geometry or texture memory allocated.

Actual GLES3 llvmpipe raster test compiled current shader expressions with five authored GLBs and textures. Static storm frame exactly equals calm summer; zero-wind animated frame exactly matches static; animated time/wind changes 9,689–20,695 pixels depending on species; three deciduous species still become exact wood-only in winter, evergreen controls remain exact. GPU harness is offscreen GLES, not native Android or Godot frame-time certification.

## Largest next bottleneck (observed rather than guessed)
In the same whole real scene, natural vegetation/objects: 1,043 instances, 457 per-chunk art groups, 826 surfaces, 197,734 triangles (77.5%). Citizen arts/markers: 38 nodes, 102 surfaces, 16,332 triangles (30 exact citizen picks retained); coarse horizon 36 nodes/18,432 triangles; fine ground 25/12,800; wildlife 11/6,615. Geometry surface candidates are not actual GPU draws; camera frustum and renderer may submit fewer.

After the stable APK, prioritize:
1. Instrument per-species and per-pack triangle/surface contribution while preserving old seed/world saves. Verify which R1 natural assets lack a genuine R2. Current legacy policy admits only 100 verified geometric far tiers; V1 mobile canopy role admission is separate and strict. No unverified mesh fallback or source replacement. Expand only exact asset roles with preserved silhouette, same skin/UV/material layout and no missing source identity.
2. For mature stationary vegetation only, combine exact same (pack, mesh node, variant, material) within bounded 2×2 chunk sectors, not the entire window. Maintain per-instance stable source IDs, exact transforms and custom phase; use explicit bounds and source chunk index to retain picking. Never combine falling trees/lifecycle removals; invalidate only changed source chunk group and retain unaffected rows. Enforce geometry/instance budgets, record distinct affected IDs, and test camera rebasing, quality switching, panning, pan-back, felling/replant, seasonal changes, older saves and picking against the same golden identity ledger. Compare actual draw calls on the physical phone. Keep old per-chunk path as feature-off fallback.
3. Do not reduce living/source identity counts, invent an R2, collapse material alpha variants that change their real look, or claim lower PSS/FPS from triangle counts alone. If V1 compact derivatives ship, compare exact selected tier to legacy windows. Test dry/forest/wetland high-density seeds, all zooms and real physical GPU counters/thermal/PSS before promising a frame rate.

Commands from staged/imported project:
    godot --headless --path . --script res://game/tests/verify_performance_terrain_presentation.gd
    godot --headless --path . --script res://game/tests/verify_performance_scene_geometry.gd
    godot --headless --path . --script res://game/tests/verify_selective_felling.gd
    python tests/verify_phenology_gles.py

### Exact priority species from the real settlement
The final complete scene regression passed 17/17, including an actual finite accepted wood harvest under Performance, an actual falling R1 group with nonzero journal-derived fall basis, unchanged fall journal and static decorative wind. Headless cannot independently read a GPU instance transform; the test asserts exact transform on display-capable runs. Existing selective-felling gameplay regression passed 22/22 (selected 240 wood units, two separate retained sources, ordinary 240 units).

Eight measured R1 species account for 138,812 triangles (70.2% of natural geometry, 54.4% of scene geometry). Their original R2 nodes are all six-triangle crosscards, not verified geometric canopy. Do not enable them globally merely to reduce the count.

| Actual ID and species | Resident instances | Original R1 triangles per model | Total R1 triangles | Surfaces across groups |
|---|---:|---:|---:|---:|
| PLT-000055 Willow bark | 91 | 280 | 25,480 | 46 |
| PLT-000149 Maple | 109 | 196 | 21,364 | 50 |
| PLT-000028 Beechnut | 103 | 176 | 18,128 | 48 |
| PLT-000001 Wild apple | 84 | 200 | 16,800 | 50 |
| PLT-000029 Chestnut | 85 | 184 | 15,640 | 50 |
| PLT-000052 Fiddlehead fern | 77 | 184 | 14,168 | 24 |
| PLT-000147 Birch | 92 | 152 | 13,984 | 46 |
| PLT-000026 Acorn | 72 | 184 | 13,248 | 48 |

Willow already has an admitted V1 mobile geometric derivative at 199 triangles (not present in developer tier; check actual compact runtime use). No other top-eight identity currently has that V1 overlay role. Prioritize the other seven for genuinely new lower-poly, shape/UV/material-compatible mobile variants, preserving original archives, exact IDs, tree stage and picking; do not substitute a different species. In addition, up to 362 original material-surface candidates across these eight can benefit from spatially bounded exact same-species batching, if supported by actual culling and picking proof.
