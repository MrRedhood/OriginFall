# Premium mobile menu and world selection

Original Android-oriented OriginFall main-menu presentation:
full-bleed original city render (the same 1280×720 195 KiB game-asset
illustration used on the loading screen), a fixed wordmark over the
landscape, a translucent parchment/sea-glass action panel and adaptive
home action rail. A transparent scenic space retains the landscape on wide
screens; compact or enlarged-text layouts put Play immediately below the
title instead of beneath promotional content. Full pages scroll without
hiding persistent navigation or feedback.

The decorative menu season changes on entry/return using its own randomized
generator, separate from every simulation seed. Spring blossoms, summer
motes, autumn leaves and winter flakes use one CanvasItem with exactly
24 moving elements and at most 15 ornament updates per second. No 3D
world, new image, shaders, particle scene trees or additional live gameplay
owner is instantiated. The background illustration is requested after the
first menu frame and released while the menu is hidden; seasonal updates
stop on other pages or in an active world.

The real bootstrap/world-load ProgressBar now displays a liquid reservoir.
Measured progress fills the exact reported width with an animated water
highlight. An unknown phase instead shows a moving ripple over an empty
vessel, with no made-up completion. Failure hides the bar, and retry or
resume retains the existing real scene/loading state contract.

## Player flows

- Home still has exactly Play, Settings and confirmed Exit. All existing node
  names, signal contracts and actual scene transitions remain unchanged.
- Play clearly separates the procedural independent planet from the
  experimental native OriginAI settlement. The latter is available only when
  the canonical extension exists; it has local native geography and a separate
  checkpoint. The player cannot mistake it for full planetary simulation.
- Independent new worlds accept blank random seeds or exact valid nonzero
  signed integer seeds. Existing save generations are never overwritten via
  Start New. The list preserves the original stat-only candidate listing and
  previous-generation recovery policy. Seed errors and stale-save feedback are
  visible in a fixed footer.
- Settings has audio, accessibility, graphics/performance groups and a fixed
  Save Preferences action. Pending changes are never applied before the
  validated storage write succeeds. The original viewport scaling, FPS cap,
  audio bus and simulation-time isolation are preserved.
- All primary menu buttons have a conservative 60 logical-unit touch target;
  Android uses display density and logical-to-screen transform to approximate
  an additional 48dp minimum where usable system data is available. Form
  controls use the same touch height. Insets use Android's reported safe area
  converted to logical coordinates, with bounded fallback margins.

The original runtime smoke probes remain compatible: PlayButton, SettingsButton,
ExitButton, WorldSeed, StartNewButton, NativeSettlementButton, LoadSeed_*,
BackButton and the Settings control IDs are unchanged. The existing scroll
container and real screen-coordinate APIs are retained. No automatic world
creation, save deletion, player actions, simulation effects, or decorative
unimplemented gameplay has been added.

## Evidence and limitations

Headless Godot actual menu interaction tests cover 720×480, 960×600,
1280×720, 1600×720 and 2400×1080 logical landscape at 100%, 125% and 150% menu
text sizes. Actual scenic/loading QA covers all four season effects, bounds and hidden processing, release/reload of original art, exact water fractions, and indeterminate/failure/retry states. The prior settings/storage, menu-controller and native probe
regression paths remain separate. Android density/safe-area visual acceptance
and physical device performance remain unverified; logical touch tests are
not screenshots or hardware tests.

Settlement Survival and Banished are conceptual inspiration for a direct
world/settlement entry and clear management choices only. No original game's
UI or artwork is reproduced.
