# Optional adaptive visual quality

Graphics settings retain three existing profiles: Performance, Balanced and
Detail. Manual quality remains fixed; Auto is an explicit preference, and its
selected profile is a **maximum** tier. New Android settings default to Auto
with a Balanced maximum and the existing 60 FPS cap, starting at Performance
to reduce the initial visual cost on low-memory devices. Desktop defaults
remain the existing manual Balanced setting; previously saved schema-one manual
preferences remain manual on every platform. Graphics schema two adds the
Boolean auto_quality field, preserving strict old preference validation.

The controller consumes monotonic process-frame timestamps only when the actual
world view is eligible. It keeps a fixed set of counters rather than retaining
frame arrays, spawning workers or inspecting gameplay. It compares two-second
windows to the player's selected cap, clamped to a 35–60 cadence goal:

- two consecutive slow windows (mean exceeds 115% of target interval, or at
  least 25% of intervals exceed 125% of target) may reduce one visual tier;
- ten consecutive stable windows (mean at most 108% and at most 3% slow
  intervals) may recover one tier, never above the selected maximum;
- five-second cooldown after each change; neutral windows clear accumulated
  recovery/degradation evidence.

A very long timestamp discontinuity resets timing instead of counting as
render load. Background/focus notifications, modal map, loading, independent
frame-observation benchmark, save/restore, and scene transition suspend/reset
observation. It does not adjust simulation rate, clock, scheduler, work
budgets, native RNG, calendar, ecology, resources, jobs, character state,
or save contents. No persistent setting is overwritten by an observed tier.
On returning to the main menu the committed preference is reapplied.

## Existing actual render paths

Independent mode reuses its existing profile application: 3D viewport scale,
camera draw distance, animal-near cap, water/material/terrain quality,
bounded nearby high-detail terrain preparation and flora LOD routing.

Native mode applies only existing 3D viewport scale and native decorative
cover policy; its native chunk camera far plane is deliberately preserved.
The optional integrated native visual-quality hook refreshes only actor
presentation when present; no simulation operations are implied by that hook.
Auto uses the same existing profile values, not a separate simulation fidelity
configuration.

## Test evidence and limits

Actual Godot Linux scene tests fed explicit **synthetic timestamps** to the
same scene controller method and verified real render-property changes.
61/61 dual-world checks passed, including low-to-balanced-to-detail recovery,
two degradations, real independent camera/animal/terrain/LOD properties,
real native cover budgets and viewport scale, retained native geography far
plane and camera, separate selected maximum, unchanged full independent
gameplay snapshot and native state hash, native save/background reset,
manual profile retention, and the 720×480 native drawer layout.

The controller and actual settings persistence/UI suite passes 36/36.
The original quality suite passes 87/87, and existing save/settings and
menu/controller regressions pass. These are software behavior and headless
visual property tests; they do not measure Android GPU frame rate, memory,
battery, thermal response, or certify the 3 GB device target. Auto settings
may help reduce rendering pressure but cannot guarantee any frame rate.

Combined with the native actor reuse helper, an additional real native scene
test passed 15/15 checks: all four synthetic-timestamp tier transitions invoked
the actual render-only hook, retained the existing imported actor instance,
kept total actor builds at one, increased reuse count by four, did not replay
walking, and preserved native state/day/camera. The separate actor helper's
multi-cell projection checks verify its representative-count reduction.
