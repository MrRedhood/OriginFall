# Bounded Android performance and soak observations

Scope: OriginFall's current independent 500 × 500 km virtual world (older saved 1,500 km and 1,000 km worlds remain readable), Godot 4.8
Compatibility renderer. The Benchmark overlay is available after camp
placement. It is player-controlled, read-only except for the existing
explicit window selector, and hidden whenever a modal, build placement or
world map owns touch input. Nothing is uploaded or measured continuously in
the background.

## What the controls report

- Live engine FPS monitor, draw submissions and submitted primitives
  where a display renderer supplies them. Headless values are **unknown**.
- Resident visible geometry triangles; distinct visible citizen R0, R1 and
  R2 counts. When the renderer supplies allocation counters, temporary
  retained/retiring rig allocations are measured separately from visible LOD.
- Engine static allocator bytes and peak (lifetime allocator estimate);
  reported VRAM only if nonzero and delivered by the engine. Neither is
  Android process PSS or actual GPU memory certification.
- Current game speed, 8/12 km window, resident detail/coarse chunks and
  most recent completed background-region tick time.
- A 15, 60 or 180 second explicit process-frame observation: p50, p95,
  p99 and maximum monotonic frame intervals, observed **process cadence**
  and game day at start/end. The sample stops early only if the bounded
  frame cap is reached, and marks that cap. A speed, render-window,
  graphics profile/FPS-cap or auto-quality mode change, app pause/focus
  loss, or closing/hiding the overlay interrupts the sample instead of
  mixing incompatible conditions. Camera pans and real simulation work
  may continue; the observation does not alter game speed or give stock.
- Counter sample summaries (min, maximum, mean, last, count) at no more
  than one snapshot per 500 ms plus endpoint, max 362 snapshots and
  21,600 packed frame intervals in a three-minute observation. Counter
  peaks may occur on different frames; they are not continuous maxima.
  Background tick time is the latest observed tick, not a complete
  distribution of every background tick. At most 12 most recent
  window/speed combinations are retained; Copy report makes a local JSON
  snapshot of the observations.

The wire protocol for explicit developer/debug samples emits a compact
metrics record then a matching completion record, each ≤950 UTF-8 bytes.
The process rate is named `observed_process_hz`, not display FPS. The
host parser refuses missing, truncated, duplicate or mixed identities and
invalid percentiles. An in-flight metrics record alone is not a sample.
No player identity, private save content or device serial is logged.

## Manual 3 GB Android phone checklist

1. Install the checked **player** V1 APK for your actual CPU ABI. Record
   its commit/CI artifact and your device model, Android version, RAM,
   display resolution and graphics profile. Keep the phone unplugged at
   a comparable charge/temperature if practical. A translated emulator
   is not a substitute.
2. Load a real working settlement with enough food, usable water and
   shelter for accelerated testing; note population, buildings and
   season. Do not use a fresh unsupported camp for prolonged 5×
   unless testing natural exhaustion explicitly. Save first.
3. Select Performance (or the desired fixed manual profile), 60 FPS cap,
   disable Auto quality for comparable runs. If comparing Auto, label
   it separately and restart an interrupted sample after profile changes.
4. Open Benchmark at 12 km. Select 1× in the normal HUD speed control,
   then 60 s and Sample. Pan/zoom across built and natural areas.
   Repeat at 3× and 5× without changing profile/window **during**
   each observation. Use 15 s for a quick check or 180 s for prolonged
   behaviour. Verify all three observations complete; game day progress
   is actual and may be budget-limited at high speed.
5. Repeat at 8 km, with comparable camera and population. The current
   production window is bounded to 8–12 km (10 km via supported
   configuration); **16 km is not supported by this current build**.
   Do not use hidden overrides or claim a 16 km result.
6. Verify p95/p99, active triangles, LOD counts, background-tick
   timings and visible chunk counts. Watch for repeated stalls,
   missing ground, frozen agents, save failures or OS termination.
   At 35 FPS, 28.6 ms is one frame; at 60 FPS, 16.7 ms. These are
   interpretation targets, not guarantees. Repeat after 10–15 minutes
   of actual play to detect heat or memory pressure.
7. Tap Copy report and share the JSON voluntarily. Phone-only testing
   works without ADB; unmeasured PSS/thermal remain unknown. Never
   substitute the host headless process rate for phone FPS.

### Optional authorized ADB collector (no device mutations)

For an explicitly connected device, open the debug/player preview and
keep it foreground. On an ADB host (or authorized local Android ADB
client), run for a new output path:

    python world_generation/tools/android_soak_telemetry.py --serial DEVICE_SERIAL --window 12 --seconds 60 --speeds 1 3 5 --output phone-soak-12km.json --operator-physical

Use `--operator-physical` only when the operator confirms a real phone;
the script separately checks emulator indicators/ABI and never
automatically certifies physical hardware performance. It does not
install, restart, clear logs, alter settings, simulate taps or change
world state. Select each requested speed and start its sample in the
game. For a release build with no explicit debug receipt use the
in-game Copy report instead.

The collector filters the exact app PID and refuses process changes.
It samples Android `dumpsys meminfo` total PSS and, on API29+, thermal
service status/available Celsius readings, every 5 seconds by default,
with bounded timeouts. It aligns only fully contained device-clock
observations to the completed sample (whole-second uncertainty margin);
unknown/unsupported/permission-denied PSS or thermal values remain
null. Peak PSS is the maximum **sampled** PSS, and thermal status is
coarse OS severity, not CPU/GPU frequency or proof of throttling.
If collection times out, ends early or receives malformed records, the
partial report is explicitly failed. The process never claims a 3 GB
physical device without actual operator-provided evidence.

## Archived 2026-12-31 local evidence

These measured 1×/8×/120× rows are retained exactly from the older build. Do not select these retired rates in the current game; they are not new 500 km or current performance measurements.

[Machine-readable baseline](android_soak_headless_20261231.json):
exact source 5cf90050e52ab44e26d73dfa2b6a60f0eb43076d, regenerated V1
174 packs (221,781,168 raw GLB bytes; 669 verified Git source blobs),
Godot 4.8 headless, 30 actual settlers with finite **test-only** supplied
rations and eight real shelter construction plans. These are never
granted to a normal player. 61/61 local harness assertions and complete
three-speed wire reconciliation; another earlier repetition also
completed all three requested 15-second samples.

| Requested speed | Actual process interval count | p95 ms | p99 ms | Calendar days |
|---|---:|---:|---:|---:|
| 1× | 846 | 22.306 | 28.952 | 0 → 2 |
| 8× | 769 | 24.618 | 212.190 | 2 → 17 |
| 120× | 878 | 24.357 | 35.415 | 17 → 35 |

The final core overlay rerun passed **69/69** assertions including
compact 640×320 panel containment, five physical ≥48 px touch controls
and the renamed complete process-cadence/visible/allocation wire receipts.
The additional samples are in the same machine-readable report:
p95 27.887/28.688/26.060 ms, p99 39.891/232.273/55.431 ms,
game day 0→2, 2→16, 16→34. These are repeated headless observations, not
screen FPS.

The 120× request advanced only 18 game days in 15 real seconds; the
bounded scheduler did not achieve that requested multiplier. The
8× p99 spike is real optimization evidence, not hidden by averages.
This baseline predates the combined citizen-visible/allocation metric
correction and further performance work. It is not a fresh combined
release benchmark. Actual host display, Android PSS/thermal, physical
device FPS and prolonged battery/thermal behaviour remain separate.

The V1 CI host lane runs the same fixture in headless and software GLES
and validates the complete emitted receipts with the common Python
parser. The host container used for the baseline could not create an
X11 UNIX socket; software rendering is verified by that CI lane, not
invented locally. Actual Android/physical phone testing remains explicitly
pending until the corresponding real workflow/device run completes.
## Additional Phase 3 stress evidence

- [Actual pan/zoom](stabilization_phase3_pan_sweep_20261231.json): 69/69,
  twelve distinct far map locations plus a return to the real camp, no
  citizen or stock changes while paused, same thirty citizens rehydrated.
  Reproduce from an isolated, imported V1 stage (never the player's save):
  copy `world_generation/tools/verify_phase3_pan_sweep.gd` to
  `$stage/tests/verify_phase3_pan_sweep.gd` and the exact
  `world_generation/tests/fixtures/confirm_camp.gd` to
  `$stage/tests/fixtures/confirm_camp.gd`. Run `godot --headless --path "$stage"
  --script res://tests/verify_phase3_pan_sweep.gd` with fresh
  XDG_DATA_HOME, XDG_CACHE_HOME and XDG_CONFIG_HOME.
- [Extended actual headless soak](stabilization_phase3_extended_soak_20261231.json):
  identical runtime code, three samples of 60, 60 and 180 seconds
  rather than the CI fixture's default 15 seconds. The test-only harness
  selected the existing duration control's indices 1, 1 and 2 for 1×,
  8×, 120×, respectively. Increased the wait deadline to duration + 20
  seconds and required the full selected duration. All 72 assertions
  passed. A host parent sampled /proc/<pid>/smaps_rollup every five
  seconds and recorded child max RSS with getrusage; this is not
  Android PSS or proof of long-term leak freedom.
- [Synthetic registered regional scale](stabilization_phase3_regional_scale_20261231.json)
  is the existing region-ledger test at 100, 1,000 and all 22,500 region
  cells. It does not instantiate 225,000 individual citizens. Exact
  finite goods, population and save/restore match across budgets.
