# Phase 3 — Citizen rendering projection

Baseline: `5cf90050e52ab44e26d73dfa2b6a60f0eb43076d`. This is a presentation-only change, not a change to population, survival, families, job assignment, or saved state. The .35-second refresh now requests a bounded render projection from the survival owner: a single scan of lifetime IDs, sorting living IDs only, and up to 64 lightweight identity rows with the existing adult/minor preference. Only the selected eligible workers receive visual worksite targets; the building owner supplies the same ordered prefix via `resident_sites(limit)`. All simulation still uses the authoritative full workforce. Same-day changes are observed immediately without caching by game date.

R2 crowd buckets reuse bounded power-of-two MultiMesh buffers and track actual visible count. Capacity shrinks after large drops; culling bounds and inspection use only actual published transforms, not spare buffer slots. Stable-ID camera following survives roster replacement and visual age/tier changes while its target remains admitted, and a dead or unrepresented target is not invented. No changes to the 64 visible cap or four-close cap.

## Reproduction and measurements

Run from the repository: `godot --headless --path world_generation --script res://game/tests/verify_citizen_render_projection.gd` after normal stage import. The fixture constructs 256 living, 1,024 lifetime identities and 100 real family pairs, compares the old full living/workforce rows followed by the previous selection against the new projection. Five warmup pairs, 100 timed pairs per execution, alternating measurement order. Three fresh executions on Godot 4.8 Linux x86_64 shared runner; exact raw output and median in the companion JSON.

| Metric | Baseline | Candidate | Reduction |
| --- | ---: | ---: | ---: |
| 100 paired rounds, median microseconds | 890,199 | 104,446 | 88.27% |
| Retained temporary projection static memory | 899,316 B | 50,844 B | 94.35% |
| Serialized output size (diagnostic, not memory) | 197,629 B | 8,088 B | — |

Normalized selected view SHA-256 for all three: `4825bf73e518a1c1cd18be9419598d5fef5b867ae6286ce541ed0c525348964f`. Projection tests also verify unchanged authoritative state snapshots.

| Local legacy V2 headless test | Passed |
| --- | ---: |
| `verify_citizen_render_projection` | 34/34 |
| `verify_city_citizen_survival` | 206/206 |
| `verify_settler_pause_arrival` | 15/15 |
| `verify_real_camera_gestures` | 54/54 |
| `verify_virtual_game_entry` | 188/188 |
| Total distinct assertions | 497/497 |

No physical Android RAM, FPS, GPU memory or thermal conclusions are drawn from this synthetic CPU projection benchmark. A static allocation delta for the temporary result is not session/PSS memory. The single-triangle MultiMesh fixture tests real Godot resource allocation and exact visibility semantics; headless uses CPU-published transforms, and non-headless runs additionally assert actual renderer transform read-back. Actual V1 asset import/renderer and physical Android verification remain separate acceptance gates.

## Follow-up: visible counts versus pending retirement

A host soak reported peak R0=5; inspecting the actual renderer showed the near selection is capped at four and retirement synchronously hides its actor before deferred deletion. The old metrics mixed visible actor rows with all still-allocated weak references. Metrics now report only in-tree visible, non-retiring individuals, and separately expose `individual_allocated_actors`, `individual_allocated_close`, and `individual_allocated_triangles`. Instantiation still uses conservative allocation accounting, including pending retirement, so its guard is unchanged.

The focused suite now passes 37/37, including the real node retirement fixture: 4 visible/8,400 triangles versus 5 allocated/10,500 triangles before deferred free, then 4 allocated after the frame. The unchanged existing legacy active-budget test passes 21/21 with its actual founder GLB. The V1 imported geometry/animation/crowd regression passes 180,837/180,837 checks on 78 imported tiers, 96 motion clips, and 127,327 sampled skin vertices. Actual near metrics: 30 individuals, 4 R0, 21,399 triangles. Actual R2 metrics: 30 visible instances, 4,200 triangles, 18 buckets; test also independently checks bounded capacity for each bucket. The benchmark's prior 34-check runs remain recorded separately because those measurements preceded the three retirement assertions.
