# OriginFall — construction, maintenance and production interaction

**Implemented and locally verified Godot slice.** No OriginAI integration, no NPC workforce simulation, no public repository or duplicate asset binaries. This is a replaceable local game simulation adapter plus render-only/user-facing controls, not the final 10,000-building catalog.

## Actual delivery

- `game/scripts/building_construction.gd`: authoritative local player construction/maintenance commands, shared resource receipts, manual abstract crew capacity, location assessment, stable records, covered save validation, ordered production/construction calendar.
- `game/scripts/building_presenter.gd`: independent view of copied state, actual imported exterior mesh selected per instance; no inventory, time or simulation changes.
- `game/scripts/construction_panel.gd`: independent touch UI, reads immutable copied snapshots, dispatches commands. Can be redesigned/replaced without altering the simulation.
- `game/data/building_definitions.json`: **95** canonical civilian building definitions: all 49 original rows preserved unchanged, 46 additional exact existing BLD/PBL station exteriors. Each references exact canonical resource IDs, historical era/technology, stages, baseline hours, condition and maintenance, source and visual pack. Current 73 exact terrestrial station types bind **453 of 457** authored recipes. This is construction-station coverage, not a claim of fully simulated industrial operations; 28 newly added stations covering 97 authored recipes are explicitly operation-blocked because required electricity, process utilities, wastewater, cold chain, hygiene or instrumentation are not yet modeled. Four space/sealed-environment stations remain unplaceable and are documented separately.
- `game/data/building_asset_manifest.json`: 30 exact existing checked canonical GLB source paths, SHA256 and Git-blob SHA1, 451 distinct selected runtime mesh roles; 73,185,628 source bytes. Assets remain in original private-repository locations.
- `tools/stage_building_assets.py`: stages and validates only these allowed verified source blobs into ignored `game/building_assets/` for Godot editor import/export, not duplicate committed assets. Run from any cwd: `python world_generation/tools/stage_building_assets.py`.
- `game/tests/verify_construction.gd`: actual Godot 4.8 headless integration covering construction, ledger, real geography, presenter and the actual panel button signal.
- The additive station coverage report and exact authoring source references identify the prior 49 immutable rows and new site/material/stage choices. See STATION_EXPANSION.md for scope, source provenance and explicit limitations.

## Authoritative integration and stable interfaces

The authority is a RefCounted local adapter. The future native/OriginAI adapter can provide the same command and snapshot interface rather than running both owners concurrently. World geography and ledger/production are dependencies, not duplicated state.

Initialize:

```gdscript
var construction = preload("res://game/scripts/building_construction.gd").new()
var building_defs = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
var ok = construction.configure(world, production, building_defs, 0, 2)
```

The world provides `world_seed`, `assess_site(lat,lon,diameter_m,day)`, `sample(lat,lon,day)`, `distance_m(lat_a,lon_a,lat_b,lon_b)`, plus `local_xy()` and `anchor_height` for the rendering view. Lat/lon are spherical radians (same as the planet geography; never render-global float32 coords). All placement records contain stable `BUILD-00000001` style IDs and copied canonical definition IDs. Cancelled records persist to prevent identity reuse. Geometry is not authoritative: site clearance uses the conservative bounding circle of the largest actual mesh extents across selected authored roles, which may exceed the nominal footprint in source planning, with one metre between structures. Water, slope, soil, wetland proximity requirements and geographical hazard cautions affect the actual command; conditional sites require explicit acknowledgement and incur additional wear. No terrain excavation, arbitrary underground construction, overhang attachments, bridge routing, road network or biological clearance simulation is invented. The current site model does not yet check every nearby natural obstacle, property right or full geotechnical hazard; build locations should eventually account for authoritative vegetation clearance, zoning and logistics.

Time is integer **actual simulation days**, construction labor 8 person-hours/day per allocated manual crew member. Default pool of two is an explicit game fixture/workforce capacity, not a count of actual NPCs. Assigned construction plus active production workers share the pool. There is no magic material income: blueprints can be planned without stock, but every necessary stage reserves real canonical stock via production. Previously completed stages are consumed; cancellation releases only unconsumed current escrow. A repair consumes a separate numbered maintenance reservation after actual work. It is not automatic: a damaged structure cannot start production below condition threshold. Each building retains a unique persistent instance ID; no direct scene instantiation creates a building.

Recommended root clock path:

```gdscript
var result = construction.advance_calendar(target_day, work_budget)
# Call again with the same or a higher target while result.pending.
# Use result.ok to detect a real blocker; do not advance other time owners over it.
```

On configure the adapter captures the production-hour offset relative to the initial construction day. The first calendar call activates synchronized mode at an exact boundary. Each next day processes the 24 corresponding production hours, then deterministic sorted building work/maintenance/repair. This ordering prevents newly finished buildings from producing yesterday. Production escrow and construction commands are blocked while the combined day or production hour is incomplete. If an ongoing managed production job's structure falls out of operational condition, the next boundary returns its escrow through the production owner; if release cannot fit stock capacity, the calendar reports an explicit blocker rather than processing the invalid station. Do not advance production separately while combined calendar mode is enabled. `advance_budget(target_day,budget)` is a construction-only compatibility/test seam; do not mix it with synchronized mode. One budget unit represents one production-hour/unit work or one construction building/day work, preserving completion across chunk sizes. Calendar is explicitly decoupled from wall-clock/FPS.

Read methods return copied data:
- `definitions()`, `definition(id)`
- `list_instances(include_cancelled=false)`, `get_instance(id)`, `progress(id)`, `workstations()`, `is_operational(id)`
- `assess(definition_id,lat,lon,day,techs=[],era="Stone Age")`: structured result, blockers, cautions, material shortage, exact slope and terrain.
- `recipe_quote(instance_id,recipe_id,techs,era,workers=1)`, `workforce_snapshot()`, `current_day()`, `pending_work()`

Command boundary `execute_command({api:1,action:..., ...})`:
- `place`: definition_id, lat, lon, day, techs, era, accept_conditional.
- `set_crew`: instance_id, workers.
- `cancel`: instance_id. Only unfinished structures can be cancelled here; demolition is not implemented.
- `repair`: instance_id. Requires completed building with condition loss, no active job.
- `start_recipe`: instance_id, recipe_id, techs, era, workers.
- `cancel_recipe`: job_id. Only the adapter's local BUILDJOB IDs.

All results are explicit `ok/reason` and optional assessment, instance, quote, job. Root/session authority must verify that supplied progression context is actually earned/unlocked; the UI does not independently unlock technologies. Recipe type is checked against the exact built, operational BLD/PBL instance, not a generic workstation; production job IDs are monotonic `BUILDJOB-00000001`. Job starts reserve inputs and lock the station, actual hours/crew and recipe completion occur in the production engine. No free recipe output, no UI credit grant, no implicit stock or arbitrary input keys. The ledger quantities are canonical integer **abstract stock units**, not actual kilograms, geometry-engineering quantities, mass/temperature/pressure instructions, or scientifically calibrated yields. Source hours and dimensions are adapted where available and provisional where the old plan did not specify them.

The definitions cover primitive shelters, early housing, storage, gathering/processing workshops, grain mills, fiber processing, leatherworking, early and later industry, civilian modern laboratories and freshwater treatment facility exteriors. Storage capacity is nominal metadata and does **not** yet constrain the shared production inventory; water/sanitation/services are not automatically produced by completing a building. Construction and processing use concrete canonical resources and recipes, not made-up building material names. No operational mining, welding, chemical, military or other hazardous engineering is included. A structurally complete station with explicit operation_blockers fails recipe_quote/start_recipe until the corresponding services are genuinely implemented; this is not inferred from a completed exterior. Newly added freshwater treatment placement also requires an actual dry, accessible freshwater margin, while source type, treatment quality, intake permissions and watershed services remain unverified. Advanced building utility networks, prefabrication, delivery routing, construction logistics, interior activity, ownership, zoning, ecological impacts, natural hazard damage beyond basic wear, and complete economy are future systems.

## Save/restore

`snapshot()` contains save schema 2, catalog fingerprint, exact canonical decimal-string world seed, authoritative day, monotonic instance/recipe serials, assigned crew pool, enabled/offset calendar state, partial work cursor, exact stable records and receipt linkage. Serialize together with `production.snapshot()`, settings/context, and root full-world state in the root's atomic save transaction. Instantiate fresh dependency objects before restore. Restore production first; then `construction.restore(data)` validates all building stages, exact consumed/reserved/released receipts, repair history, completed/pending record/cursor days, world seed, catalog fingerprint, job→actual station identity, absence of orphaned construction receipts, worker capacity and footprint conflicts before mutating building state. Do not overwrite an existing good save with an invalid component. Retain original data for any future catalog/format migration; save schema 1 safely accepts only finite integral numeric seeds within ±(2^53−1). Version 2 requires canonical decimal string and preserves the complete signed 64-bit range. Append-only predecessor catalog fingerprint is recomputed from its unchanged prefix (including prior metadata); predecessor saves may contain only prior IDs, arbitrary hashes or changed rows remain rejected. No silent conversion of ambiguous seeds or incompatible state. The root session is responsible for all-component commit/rollback, disk recovery and actual storage file handling.

## Player panel and rendering

`panel.bind(construction, production, context_provider, command_dispatch=Callable())`: context callable returns actual `{lat,lon,day,techs:Array,era:String}`. Use `construction.current_day()` as the day; caller supplies its world cursor location and progression authorization. Default dispatcher is the authority command function; inject root dispatcher/middleware as needed. The UI dynamically shows definition/era, real clearance and site blockers, risks, material totals and available inventory, stage progress, condition, actual worker pool and repair/cancel, available production recipe quotes, actual inputs/outputs/minimum hours, active/completed job details and searchable stock. A prohibited site stays disabled after refresh. The panel never credits inventory, creates technologies, advances simulation or owns jobs. Set it visible/hidden within a root CanvasLayer on Android and call `refresh()` on view/authoritative changes; do not re-create the whole UI/frame. Option buttons support all current choices. Player-facing UI went through actual button-signal tests, not screenshot-only assertions.

`presenter.bind(world,construction)`; `presenter.refresh(lat,lon,max_distance_m=420)` from root view update/while local scene loads. It selects up to 48 nearest actual records within radius, lazily loads one allowlisted pack at a time using Godot threaded resource loader, retains at most three pack caches and references only the requested individual meshes. It discards offscreen nodes without touching authoritative simulation or inventories. Existing BLD construction and damaged shapes use actual imported `_frame`/`_damaged` geometry. Planned blueprints have explicit translucent proxy. PBL checked industrial packs only provide R0/R1/R2 (no actual construction/damage geometry), so a proxy tint labels planned/under-construction/condition-failed visual; do not claim new PBL stage meshes. The root can inspect `view_snapshot()` mapping BUILD IDs to exact geometry and local positions. Models are existing verified exterior art; no interiors or new asset creation counts.

## Verification

Actual expanded Godot 4.8 Compatibility headless regression passed **599 checks, 0 failures**, with separate station/seed/migration suite **184 checks, 0 failures**. Covered 95 definition/configuration, 453 exact station-bound recipes, 30 exact GLBs/451 required mesh roles; real planet atlas/environment site and geodetic overlap; visual clearance beyond nominal footprint; explicit conditional and malformed flag, water/slope/saturation/technology/era gates; finite staged transactions; cancellation refund, idempotence, crew pool; maintenance and wear; incomplete-day/combined-hour save restore and deterministic equal snapshots across work budgets; corrupted save/receipt/fingerprint rejection and production ledger audit. The user-facing button path selected and placed a real BLD-000133 station, advanced the shared calendar, selected and started the actual recipe with exact inputs, produced 8 green firewood, constructed BLD-000132 and ran the dependent dry-firewood recipe from conserved prior outputs. Actual presenter resolved individual imported meshes (not entire source pack), then unloaded when out of distance; authoritative data remained independent. Search and completed job details via the actual UI were tested. Exact existing GLB Git blob hashes and SHA256 were verified against the 30-pack manifest. The expansion suite constructed a real wheat mill, reserved finite inputs, produced 8 flour plus 1 bran from 10 grain, rejected powered sawmill production without utility service, validated freshwater margin and restored prior 49-building/364-recipe saves without altering their existing ledger. 64-bit seed extremes and legacy-safe integer boundary checks passed. No physical Android FPS/memory target has been validated by this module; overall export/build and mobile physical measurements remain separate.

From repository root after staging all needed packs and Godot import:

```
python world_generation/tools/stage_building_assets.py
godot --headless --path world_generation --editor --import
godot --headless --path world_generation -s game/tests/verify_construction.gd
```
