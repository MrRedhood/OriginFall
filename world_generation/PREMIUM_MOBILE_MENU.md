# Premium mobile menu and world selection

Original Android-oriented OriginFall main-menu presentation:
restrained forest/slate gradient, warm accent, existing original emblem,
readable large title hierarchy, and an adaptive home action rail. On narrow
landscape or larger accessibility text, Play is placed before the hero instead
of below promotional content. Full pages scroll without hiding persistent
navigation or feedback.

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
text sizes. The prior settings/storage, menu-controller and native probe
regression paths remain separate. Android density/safe-area visual acceptance
and physical device performance remain unverified; logical touch tests are
not screenshots or hardware tests.

Settlement Survival and Banished are conceptual inspiration for a direct
world/settlement entry and clear management choices only. No original game's
UI or artwork is reproduced.
