# Independent-world live touch construction review

## Implemented

The existing Build / Projects / Craft / Stock workshop remains the same management system. The placement panel now watches the actual camera-centre construction context and the selected definition's real available materials every 0.18 s while the visible Build lane is active. Unchanged context/stock produces no repeated geographic assessment. Existing world-generation and vegetation-clearance boundaries remain authoritative. The current assessed footprint follows actual touch-map movement; pending work is explicitly gray, never falsely green.

A plan review is tied to the exact world binding, blueprint ID, location, day, cardinal rotation, technology/era entitlement, actual site result, cautions/blockers, first-stage stock deficit, available crew and real obstruction IDs. Rebinding an owner, moving, changing relevant site conditions or resources, rotating, closing or canceling clears prior risk approval. A too-quick confirm or tree-clearing click before the live UI refreshes performs a fresh read-only assessment; if it differs, it sends **no command** and requests review of the new quote. Stable quotes still go through the original owner dispatcher, which independently revalidates construction and reserves/consumes materials only at the correct stage. Volatile cache diagnostics are not part of risk approval.

The Build lane shows measured slope and definition limit, soil, actual footprint, cardinal rotation, location/day, required crew-hours, material needs/available stock and first-stage deficits. Shortages do not falsely prohibit a planned blueprint: the real owner permits a plan, auto-assigns up to one available crew, and later stage work waits for materials. Project presentation displays actual construction labor and progress, not an invented elapsed-time prediction.

The existing 48-vertex closed terrain ribbon remains unchanged. A separate 9-vertex, no-collision, no-shadow arrow shows authored cardinal direction: 0° north, 90° east, 180° south, 270° west. It does **not** claim to identify a particular building's entrance. Cancel / Resume preview toggles render-only state; it does not cancel placed projects, alter stock or create a building. Both ghost meshes clear on close/tab change.

No building definitions, construction finance/resource authority, save schemas, era gates, placement overlap rules, main menu, native scene, or assets were changed. No road/infrastructure constraints were invented where no authoritative data exists.

## Verification (Godot 4.8 host, actual staged assets)

- New focused real construction/production owner suite: 70 checks, zero failures. Controlled terrain fixture supplies exact storm/water/slope cases. Includes stale touch/condition/clearance clicks, live stock updates, rotate, preview cancel/resume, real planned record with zero material reservation, default crew assignment, completed staged work, resource conservation and distinct-owner rebinding.
- New actual menu/world/viewport touch suite: 14 checks, zero failures. Real InputEventScreenTouch/InputEventScreenDrag changes camera target, live quote follows, cardinal ghost is rendered, real GUI cancel/resume works, state/stock hashes stay equal, normal scene teardown.
- Original regressions unchanged: construction 599; cardinal rotation 66; cross-owner view binding 53; local water 141; spatial index 1,136; actual site-clearance UI 27; mobile workshop navigation 270. All zero failures. Total across nine suites: **2,376 passing checks**.
- Both new tests also passed the strict independent regression runner after a fresh full asset import: selected_pass, two scripts, exit zero, no unexpected diagnostics. Focused review 2.768 s; actual touch 7.106 s (host test execution, not FPS). The runner/coding CI registration is supplied as an additive patch preserving other agents' entries. Actual remote GitHub CI and other unselected tests are not represented as executed by this isolated lane.
- Physical Android performance/touch UX on a real device remains unverified. Host real-scene tests exercised Godot GUI/input and real local simulation; they are not Android FPS measurements.
