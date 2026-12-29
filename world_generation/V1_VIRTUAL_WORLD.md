# Finite seamless V1 world (Android 7+, Compatibility)

## Domain, authority, coordinate schema

The new independent New Game route generates a deterministic square **1,000,000 m × 1,000,000 m** (1,000 km × 1,000 km, area 1,000,000 km²). Coordinates are non-wrapping, half-open `[0, 1000000)` on both axes. A world boundary vertex can be sampled at exactly 1,000,000 m; player transactions, camera addresses and ecological sources cannot cross the boundary. This replaces the active spherical preview for new games, not the historical source files or old saves.

`virtual_world_coordinates.gd` validates and round-trips the tuple:

- `region_id`: row-major 10 km region (0..9,999; 100×100 regions).
- `chunk_x, chunk_z`: absolute 128 m integer indices (0..7,812).
- `local_x, local_z`: scalar metres inside the chunk. The positive terminal chunks are exactly 64 m wide where the map ends, not rounded outward.

The virtual world stores the render origin as an integer global chunk and the camera transform as render-local metres. The saved camera tuple is canonical and checked against the compatibility position. Existing independent construction, wildlife and resource authority still uses its validated double-precision latitude/longitude codecs **as a linear planar metre encoding** (not spherical distances): the adapter translates without allocating globe data. Physical distance, terrain queries, camera transforms, resource habitat choices and site checks use the new planar world. Full migration of all existing entity/plant/save record schemas to tuple-only fields is a separate task.

The source planet's bytes, old sphere-generation code and archived saves are not deleted. Old checksummed geography identifies its legacy mode. A full developer/recovery build may open those saves; a compact V1 release explicitly directs incompatible archived saves to the recovery build, does not modify their files, and disables legacy native/geographic experiments requiring archived art. The native five-founder mode and independent 30-settler mode remain different authorities; this change does not pretend OriginAI's historic local chart is the new global square.

## Procedural geography

New terrain uses reproducible seed fields in physical metres: broad continental relief, ridges, coherent climate and moisture, small terrain noise, three large continuous channel families and seed-dependent freshwater basin candidates. Profiles and verified flora/habitat assets are reused; the historical planet's named feature quotas, ocean sizes and 10-trillion-km² atlas are not carried over. The 256×256 RGB square overview is produced from this actual terrain, not the previous 1000×500 planet atlas. It occupies 196,608 raw CPU image bytes. The new geography identity is a compact seed/contract marker and checksummed environment profile contract. The historical special numeric seed no longer forces old flora in a new virtual world.

## Sliding render window and origin shifting

- Startup default is 12 km (`originfall/virtual_world/render_window_km` in project settings). Runtime UI Benchmark selector and user CLI `-- --render-window-km=8` (or 12, 16) configure it; hard maximum **16 km**.
- The coarse ring is aligned 2 km sectors: 16/36/64 sectors at 8/12/16 km respectively; each sector is a 16×16 quad grid, 512 indexed triangles. Exactly 8,192/18,432/32,768 coarse terrain triangles at full residency.
- Fine terrain uses the existing 128 m chunks; 5×5 max near ring (25 detail holders). Terminal 64m strips/corner have clipped indexed geometry, no out-of-domain cells or degenerate triangles. A 5×5 shader mask removes coarse surfaces exactly where real fine surfaces are resident. Perimeter skirts avoid open ground gaps at the varying detail boundaries.
- Only one coarse-worker preparation and one uploaded coarse mesh per frame. Detailed terrain retains its existing separate work queue. Worker inputs use immutable seed fields and a snapshot of the origin, with no scene/GPU work in workers.
- Active root rebase threshold is 512 local metres. Translation delta is a multiple of integer 128m chunks. Existing resident fine mesh nodes, vertices, decoration local offsets, geographic plant IDs and retained coarse sector meshes are moved/rekeyed, rather than rebuilt. Work produced from stale fine origins is discarded. Terrain and water shader phases preserve metre-scale patterns across rebase. Large deliberate overview jumps reprioritize sectors and regenerate absent detailed chunks, without a modal loading screen. Terrain/asset pop-in is still possible during very fast long-distance navigation, and must be observed on low-end physical hardware.
- Authored plants retain bounded MultiMesh decoration groups. V1 ordinary completed buildings use sector batches; far placed-building status markers are read-only, window-clipped 128m batches. V1 citizen and fauna render tiers use the approved model registries; an unstaged required V1 model/card fails closed instead of pretending to be complete. A full recovery build can legitimately keep its old art when optional V1 derivatives are not staged.

## Background ownership and persistence

`virtual_region_state.gd` supports sparse deterministic fixed-point stock changes, finite reserves, demand/upkeep, explicit seasonal rates, bounded decaying trade routes, day catch-up, cursor save/replay and explicit detailed/coarse owner handoff for registered region balances. No untouched region invents inhabitants or supplies. The current independent camp registers its **actual 30-member population**; its existing construction and stock authority is not mirrored into a new competing inventory. Existing workshop activity remains independent of the camera. The scene advances the regional ledger against its actual completed calendar day, and persists/restores the checked ledger and active render configuration with the ordinary atomic, checksummed game save.

This stage **does not** yet register actual region-to-region economics, assign tax/production rates to all player buildings, implement voluntary human reproduction, or transfer authoritative workshop resources into the coarse ledger at camera eviction. The existing independent workshop/biological simulation remains the owner of those records. Far terrain never creates individual 3D agents or physics bodies. A full off-window ecology/population aggregation/reconciliation policy remains a later integration milestone; no scalar population count is presented as a working global society.

## Verified host acceptance

- `game/tests/verify_virtual_world.gd`: 918/918 checks in Godot 4.8.stable. 625 matching seed sample pairs; all 625 sampled heights differ for another seed; 12 represented biome classes, 98 wet sample points; exact bounds and 64m final corner; identical detailed geometry/plant rows on rebase; exact shared coarse edges; 8/12/16 km residency limits. An actual isolated host run loaded 36 coarse sectors and then 64 at the opposite corner, 1.856 s for the stream sweep under concurrent QA. Max observed coarse upload 21.577 ms during concurrent host testing (earlier isolated 2.869 ms); not a physical Android frame time.
- `game/tests/verify_virtual_game_entry.gd`: 35/35 in unmarked developer source fixture before actual staged-model extension: actual menu start, legal camp with 30 residents and real finite shipment, five overlapping fine mesh nodes retained by origin shift, 8/12/16 switches and physical corner, one completed simulation day, atomic save/reload preserves exact pre-save inventory and sub-micrometre camp coordinate. Geometry counters in that source-only run do not represent deployed model load.
- Android startup and map smoke now requires actual virtual-world contract, exact 12 km 36-sector residency, 256 square overview, real adb touch zoom/drag/return with no state or camera jump, and V1 citizen-registry readiness in compact stage. The new predicates and host test exist; actual installed Android execution is a separate evidence gate.

## Physical Android 3 GB checklist

1. Use the actual compact V1 APK (API 24+, intended `gl_compatibility`), not a desktop preview. Start the same reproducible seed 20261227. Place a campfire and let all 30 settlers actually arrive.
2. Open Benchmark and select **8 km**. Pause only if comparing renderer cost; also measure while the ordinary calendar is running. Wait until the coarse ring is fully resident (16 sectors, at most 25 fine chunks). Capture the 15-second sample and copied JSON report.
3. Repeat **12 km** (36 sectors) and **16 km** (64), same location, zoom and game speed. Record median/p95/p99 if available, FPS, draw submissions, actual visible resident triangles, native/static memory estimates, reported VRAM (unknown if unsupported), Android process PSS and thermal/battery state. A zero/absent VRAM counter is not a successful measurement.
4. Slowly pinch and drag across multiple 512m origin shifts; repeat at fast zoom-out, and tap overview near all four boundaries. Inspect seam visibility, shadows/water, model popping, touch usability and memory after several complete pan loops.
5. Repeat a real build + save/reload and confirm previous stocks, citizens and structures remain unique. Never infer the target 35–60 FPS or lack of OOM from host or translated-emulator tests alone.
