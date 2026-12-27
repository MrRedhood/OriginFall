# Responsive landscape HUD / panel layout

Presentation-only. Existing scene owns controls, callbacks, world authority, gestures, graphics and all data. A small helper lays out those same controls after creation and on viewport/card-size changes. No periodic per-frame layout, no new theme, no right-hand panel data changes.

- Headline, life status and workshop status use bounded two-line regions; the longest source text no longer expands labels over controls or cards. The Status button opens the same full read-only strings in a scrollable dialog (including full signed 64-bit seed); Back closes this dialog before the existing map/profile/leave routes.
- Command/action buttons use their actual themed minimum widths, at least 42 logical pixels tall, wrapping at the available view width rather than fixed right-edge positions. Clock anchored at bottom. Existing button labels, callbacks and touch ownership remain unchanged.
- Cards retain actual controls, existing theme and right-hand anchoring; helper raises opaque card siblings in drawing and input order and normally leaves dedicated space beneath HUD. Very compact heights may raise the card to fit its measured minimum; the left construction toggle remains accessible at validated sizes. Map size is bounded against the atlas card and available height. No HUD labels draw above cards.
- Layout supports registered cards only, not whole-screen input capture; original scene input remains authoritative.

## Actual Godot 4.8 layout/input validation

Original scene at logical 960×600: artificially extended but realistic status fixtures (including exact long seed) created two out-of-bounds controls, 1,284px headline and 640px workshop label. Workshop status intersected construction card and drew after it. At logical 720×480 six controls overflowed (including +30 days, +1 year, Menu and clock).

Updated scene: **609 assertions, zero failures** across 960×600, 1280×720, 800×500, and 720×480 actual logical viewport dimensions. Actual control bounds and intersections, minimum touch target height, maximum visible lines, map/atlas spacing, live guide/gather/profile/construction cards, front-order, clock, exact full seed status dialog and Back, actual GUI input and camera non-interference tested. Example actual 960×600 construction rect (558,202,390,386), and 720×480 rect (318,202,390,266); HUD bottom 194 at these sizes. No clipping of tested action controls.

Unmodified actual 960×600 real-camera gesture regression: **38 checks, zero failures**, including selection of an actual imported plant, drag/pinch/focus-loss/desktop mouse, second UI finger exclusion, real geodesic rebase, unchanged stock/construction and menu teardown. Existing imported natural and animal meshes available through isolated imported-cache copy; UID fallback warnings resolved by existing text resource paths. No physical Android render, pixel-density or performance measurement.

From world_generation after existing pack staging/import:
    godot --headless --path . --script res://tests/verify_world_hud_layout.gd
    godot --headless --path . --script res://game/tests/verify_real_camera_gestures.gd

The HUD helper does not own shortcuts, time, recipes, gathering, inventory, model data or camera state and may be replaced later without changing saved games.
