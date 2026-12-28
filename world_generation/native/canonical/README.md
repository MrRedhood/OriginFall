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
