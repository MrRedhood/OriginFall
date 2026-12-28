# Opt-in native canonical gameplay

This is a genuine native-owned **local planar** gameplay mode, not a complete
OriginFall planetary integration. In this scene alone, OriginAI owns entity
identity, autonomous actions, world terrain, inventory, life cycle, and time.
The independent spherical workshop/ecology and synthetic workforce district do
not run. No resources or clocks are mirrored into local gameplay ledgers.
The separate spherical geography adapter still fails closed on terrain
equivalence and navigation; a matching numeric seed does not solve that.

## Build and run
Use the existing private/authorized OriginAI checkout and its built v20 shared
library that includes `originai_v20_citizen_view`.

    GODOT=godot sh native/canonical/build.sh /path/to/OriginAI /path/to/OriginAI/target/release/liboriginai.so
    godot --headless --editor --import
    godot --headless -s character_qa/verify_native_canonical_gameplay.gd
    godot native_canonical_preview.tscn

The extension has no cloud/LLM dependency. The Android build script uses API24
and exact arm64-v8a, armeabi-v7a and x86_64 targets, but Android packaging and
runtime are **not verified here**. If exported with the optional workforce
extension, both must share the exact matching liboriginai.so per ABI: ensure
the export packages one copy, not conflicting versions. Godot 4.8 interface
is required. Generated descriptors and .so files are ignored build products.
The scene needs the staged, validated human citizen assets/registry, using
the existing citizen staging process.

## Contract
* Start canonical mode with exactly 5 founders, stable native decimal-string
  IDs, names, ages and zero initial stock. The synthetic workforce is not
  used. The C bridge rejects a synthetic checkpoint by validating canonical
  founder identities and preserved names in the loaded native state.
* The rendered rectangle is native tiles [-32,32) on both axes; each tile
  represents 100m, and the four displayed chunks are native 3.2km square
  terrain categories. No subcell or spherical positions are claimed.
  Co-located citizens are grouped in the same exact cell; the selected real
  actor is rendered at its centre. Up to eight representative R1 meshes are
  visible; explicit close inspection only renders one R0.
* Citizen rows come from the real completed-day v20 ABI; pages cap 100 rows,
  and subsequent cursors are constrained to the same native rectangle.
  Unsupported biological stages/species remain explicitly counted, not
  converted into another type. Appearance uses the engine-provided seed and
  the same immutable resolver namespace across save/restore.
* A day advances only by native `advance`/resumption, in bounded calls
  (1..512 work budget, at most one newly queued day). No incomplete citizen
  page is presented. Read-only snapshots do not change authoritative hashes.
  Native stock counts are presented as native numbers, never credited or
  converted into OriginFall resource IDs.
* A travel suggestion asks native autonomous evaluation, including refusal
  reasons. It never teleports citizens or guarantees their agreement.
* Save/restore uses native two-generation checkpoint APIs in a separate
  game-private directory, including pending day work. Loading verifies
  the native checkpoint state hash and completed/pending time before
  replacing the live session. A new ephemeral session key prevents old
  render pages from being reused; appearance parameters stay native.
  The current native checkpoint format does not expose a separate scenario
  query; the scene verifies the five canonical IDs/names/ages and does not
  accept synthetic checkpoint records.
* Deliberate limits: no full spherical world authority, direct user labor
  assignment, advanced gameplay menus, physics/path integration with local
  terrain, complete nonhuman species, cloud dependencies or Android FPS claims.

## Evidence
Godot 4.8 Linux x86_64, actual approved OriginAI v20 host library (SHA256
0e8a1d97213702bdf65d6435ebe38bde3430a123481e56f20461dc28d51bf7e7):
72 gameplay assertions passed, including real founder art, native chunks,
native inventory, voluntary travel, budgeted day stepping, pending save/replay
with different budgets and failed restore preserving the current state.

## Optional native settlement autonomy and strategic proposals
The UI exposes native settlement autonomy and personal camp provisioning policy
switches; neither creates a camp or stock. Native decisions still require
actual personal reserve, health, local knowledge, suitable terrain/weather,
weekly review, resource stock and personality-dependent choice. In a host
probe, canonical founders in 12 seeds (including 20261227) survived 365 days
with both policies enabled but founded no site. In three instrumented seeds
none of the 15 founders ever held Food>=4 and Water>=4 simultaneously at a
completed day; some supplies goals were rare and fatigue high. Native reviews
occur before consumption, so this is an observed reserve/goal calibration
bottleneck, not guaranteed causal proof. Do not silently manufacture founding
or promise this toggle is enough for an initial settlement.

The native lifecycle counts and contiguous retained settlement ID invariant
permit bounded pages of at most 50 actual site snapshots. UI shows occupied/
vacant/abandoned counts, native stocks, actual project progress and exact
native cell markers. It does not map generic shelter/storage to an invented
OriginFall BLD ID. Supply and shelter/storage proposals go through existing
authoritative native APIs, requiring an actual valid member at the settlement.
Workers remain autonomous; proposals can fail, be delayed or refused. No
force-gather, forced founding, transfer, instant construction or inventory
grant appears in the player UI.

The test-only native fixture is isolated from production and establishes one
real empty canonical camp with five independently accepted invitations through
the public native API. It never injects stock. The actual Godot regression
posts Wood12/Stone6/Fiber4 supply tasks; real native autonomous gathering
supplies materials, the native proposal is accepted on day44, reserves exact
Wood10/Stone4/Fiber2, and shelter completes through native labor on day50.
This does not mean the unassisted five-founder scenario currently founds a
camp. Verify with:

    GODOT=godot sh native/canonical/verify_settlement.sh /path/to/OriginAI

28/28 actual native settlement checks and original 72/72 canonical checks
passed. Scene teardown drains pending asynchronous citizen asset loads;
Godot verbose verification had no leaked objects.

## Native camera-near terrain streaming
The native map now streams actual native chunks around its camera instead of
a fixed four-chunk arrival area. At startup exactly four native chunk tiles
are prepared; subsequent camera movement/zoom coalesces requests and allows
at most one native chunk query per process frame. A selected-chunk inspection
shares that same budget. At most nine terrain mesh/material instances are
retained. The shared flat PlaneMesh and original packed terrain detail
texture are reused. Class-dependent tint, roughness and subtle optical bump
are render-only; the ABI supplies no sampled elevation, per-cell moisture,
shoreline or physical deposit data, so the surface does not imply them.
The texture phase is an exact modulo of absolute native chunk position,
independent of the render origin. No collision or movement authority is
derived from the shader or flat visual surface.

Camera positions use native integer cells plus bounded render-local metres.
The camera rebases to a chunk-aligned integer origin when travelling farther
than 64 cells; resident markers, real checked citizen meshes and site markers
retain their actual native cell coordinates. Citizen queries are a 64×64
completed-day rectangle, quantized around the camera, never a full-population
serialization. A followed citizen is located through their actual native
entity record after each completed day before requesting the new page.
The native travel suggestion permits a target within a 64-cell Manhattan
radius of the selected native actor, then delegates all actual acceptance,
path choice, movement and arrival to OriginAI. Native world boundaries are
still exactly ±20 million tiles half-open. Camera focus can cross the original
arrival chunks without allocating the world.

The optional "Inspect terrain here" UI queries actual native terrain type,
base travel cost and stock/capacity strings on the completed day. These are
native integer game units, not kilograms or canonical OriginFall resource
IDs. The base cost excludes dynamic weather. The v20 header does not expose
temperature/rain/wind; the optional native storm-inundation proxy is shown
only when its existing ABI returns a valid value, otherwise unavailable.
No physical model, resource/deposit spawn or shared spherical geography is
invented. UI values clear on native session replacement.

Verification with actual OriginAI v20 host shared library and Godot 4.8:
`godot --headless -s character_qa/verify_native_chunk_stream.gd` passed 295
checks. Real canonical Om, seed20261227, voluntarily accepted target
(0,-33), then moved to (0,-11), (0,-22), (0,-32), (0,-33) on successive native
days and became visible in previously unloaded desert chunk (0,-2). Exact
native checkpoint restore follows his real displaced location. Real read-only
chunk views preserve the state hash; native derived cache was measured at its
128/128 cap after 35 camera pans, while presentation remained bounded to nine.
Tests include controlled ultrawide policy, extreme native coordinate edges,
phase continuity, malformed focus, and no chunk query during pending native
work. Original canonical 72/72, menu 15/15 and settlement 28/28 regressions
also passed. Host shader resources and material parameters were verified;
actual Android GPU visual/performance and complete spherical integration
are not verified by this test. On restoration, the scene locates a living
canonical founder if available. If all founders are absent and the local
view has no supported descendant, global citizen discovery remains a future
native query/UX task.

## Native time controls (mobile)
The native canonical scene opens paused. Play/Pause, one-day advance, and
the target cadence selector (1 day per 4 real seconds, 1/4/12 days per real
second) schedule the **existing native** day progression. The target is a
maximum request cadence, not a guarantee that hardware completes a day at
that rate. Slow frames never create a catch-up queue. The controller allows
only one native step/resume per process frame and at most 32 work items per
call, with at most one pending day. Legacy scene diagnostic callers may
still supply the ABI's valid 1..512 budget argument, but scene work is
clamped to the mobile limit. Direct native service APIs are unchanged.

The time caption separately displays completed native day, pending next
day, and the rendered completed-day snapshot if the view is older. Pause
stops all scheduling and preserves an incomplete day. During a paused
incomplete day the one-day control reads **Finish day**, resumes only that
pending work and stops at its completion. Automatic view refresh is
coalesced to at most four rebuilds per real second under steady fast play;
explicit camera changes and paused single-day completion can refresh
immediately using only completed-day receipts. Terrain streaming retains
its one actual chunk query per frame guard and can never query partial days.
The presentation clock supplies no invented elapsed dates, births, work,
resource effects or actor routes.

Save pauses and checks the actual native checkpoint receipt against the
last authoritative hash and completed/pending clock. Loading replaces the
native session only after validation, clears previous-world presentation,
and restores an unfinished day paused until explicit Play or Finish day.
Returning to the menu first pauses, offers **Save & leave** and **Leave
without saving**, and never exits on a failed save. A confirmed exit is
idempotent. Android application background/focus-out pauses local time;
returning to the app does not silently catch up. The selected speed and
scheduler work budget are transient presentation preferences, not persisted
native time or biological rules.

Verification with Godot 4.8 x86_64 host and the actual current native v20
bridge, OriginAI library SHA256
`0e8a1d97213702bdf65d6435ebe38bde3430a123481e56f20461dc28d51bf7e7`:

    godot --headless -s character_qa/verify_native_time_controller.gd
    godot --headless -s character_qa/verify_native_time_scene.gd

234/234 controller assertions (including explicit test-only malformed
receipt rejection), 72/72 integrated time-scene assertions. Real 12-day
native replay, starting with the five canonical founders, matched
`344db3011938eca42b84842db78664506425824f771f817d6718e938fcbfaeac`
across a paused pending checkpoint, 1/4/32-work scene slices and direct
512-work native replay. Ten fast scheduler frames reached completed day 11
with three automatic citizen view rebuilds. The integrated test verifies
actual controls/48px touch targets at two landscape view sizes, pending
checkpoint save while Play is active, background pause, failed restore
and save, save-and-leave while pending, cancel, and no post-confirm work.
Existing canonical 72/72, menu 15/15, native stream 295/295, and settlement
28/28 regressions pass. Timing policy is host-verified; Android GPU/CPU
performance and low-end physical-device latency remain unverified.

### Verified native cell-level building presentation

The renderer consumes actual completed-day native settlement/site/project
snapshots and visualizes approved existing primitive shelter and raised
storage models as **cell-level representatives**, including construction-stage
frames only when real native work exists. It is not a precise native footprint
or an independent OriginFall building owner. Eight nearby cells, at most
24 visible symbols, two immutable checked GLB packs and one asynchronous load
or model creation per frame; no authority mutation during pan or rebase.
Actual 237/237 checks: default voluntary camp day 3 has no fabricated building;
real shelter work day 44–50 and separate real storage day 51–54. Stress
rendered 4,656 triangles with bounded representatives. Checkpoint and hashes
preserved. Host harness sh native/canonical/verify_structures.sh [matching
OriginAI checkout] runs against an existing full staged visual project.
