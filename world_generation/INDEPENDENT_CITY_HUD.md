# Independent world HUD — original mobile settlement workbench

The independent spherical planet preview now uses a compact, original
city-builder HUD. This is not a port of another game's UI, and does not change
the main menu, native settlement HUD, simulation rules, procedural generation,
or existing workshop/guide/gather/cultivation cards.

## Primary world controls

- The upper band shows the actual local clock / game day, pause or active
  calendar state, camera-derived region/temperature, the latest genuine
  living-world message, and direct Map, Status and Menu actions.
- Six individually labeled inventory chips display only the authoritative
  workshop availability of maple logs, oak branches, river pebbles, common
  reed fibre, hazelnuts and rainwater. Missing availability shows “—”, not
  fictional stock. Rainwater is identified as not potable in its exact
  Status/tooltip context. Availability refresh stays bounded to 250 ms.
- The thumb dock contains Build & craft, Gather nearby, World guide,
  Cultivate, a one-tap pause/resume button, the existing speed picker, Advance
  and World actions. Narrow physical screens use compact captions; a wider
  layout restores full names. At ultrawide physical sizes stock chips move
  into the same top row, leaving more visible terrain.
- Advance contains the **existing** +30 day, +91 day and +1 year buttons.
  They use the real calendar scheduler. Automatic clock speeds remain
  Paused / 1× / 8× / 30× / 120×; manual calendar advancement explicitly
  reports its target and is not falsely described as completed.
- World actions contains the **existing** Save world, Load world, Cut tree
  and New planet actions. The latter stays hidden in menu-managed worlds.
  Save/Load still use the existing checked persistence and recovery paths.
  Menu still opens the previous confirmation instead of silently discarding
  world state.
- Status retains the full seed, world area, detailed weather, stocks,
  technical workload, actual clock and measured frame-observation report.
  The 15-second observation and Copy report are the existing real callbacks
  attached to new touch-sized buttons, not a new performance metric.

World/Advance/Status dialogs are root-canvas modal cards with dim backdrop,
explicit Close buttons and Android Back behavior. They share exactly the same
physical viewport mapping as the HUD and do not rely on platform-dependent
embedded Window title-bar sizing. Existing real scene Button instances are
reparented into these groups without replacing their callbacks.

## Scope and Android sizing

The existing physical-screen geometry helper derives safe margins and target
size from the actual viewport transform. At the tested landscape 640×320 and
1600×720 physical displays each **primary HUD** action has a measured
minimum 48px touch extent in both axes. Labels and chip typography adapt to
display scale; ordinary world cards retain their original contents and
scrolling behavior. This pass does not claim a complete redesign of their
internal text fields and tab density or physical-phone FPS.

No duplicated authoritative stock, clock or settlement state, no new model
assets and no extra environment sampling. The scene adds one read-only
calendar projection callback, while all commands retain their existing owner
bindings. The existing bounded frame-observation and stock update behavior
remain in place.

## Test evidence

- `tests/verify_world_hud_layout.gd`: actual seeded world, 745 assertions
  covering logical 960×600, 1280×720, 800×500 and 720×480; physical stretched
  640×320 and 1600×720; no overlapped primary tap targets; visible six actual
  inventory chips; exact full seed in Status; real map/profile/guide/workshop/
  gathering/cultivation cards; real physical Menu/Status/Build/Pause/Resume
  taps; real grouped Save receipt, Load owner replacement and retained
  day/stock, actual Cut tree harvest of exactly 240 maple logs, and live value
  update; real +30 day calendar request.
- `tests/verify_mobile_workshop_navigation.gd`: actual existing workshop
  navigation, search/role filters, stock/placement constraints and finite
  gather receipt. Exact chip name and balance are asserted separately.
- `game/tests/verify_frame_observation.gd`: actual Status and Start test
  screen taps replace the old internal dialog custom-action signal fixture;
  the original observation/report assertions remain.
- `tests/render_independent_hud.gd`: optional actual Godot GLES graphical
  fixture. Set `ORIGINFALL_HUD_RENDER` to an existing writable output folder,
  run using a real display (not headless dummy), and review the captured
  world, build, calendar, world actions and status images at both physical
  sizes. Host Mesa llvmpipe OpenGL ES 3.2 is not a physical Android test.
