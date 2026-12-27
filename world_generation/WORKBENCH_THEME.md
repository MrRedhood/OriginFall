# Workbench visual tokens and safe restyling

`game/ui/workbench_theme.gd` is the shared presentation-only design source for the main menu and developer world workbench: palette, typography default, regular/primary button states, focus rings, editable text and selection, dropdown/popup rows, item-list selection, card surfaces and semantic success/warning/outline colors. It imports no simulation module and exposes no commands or mutable world state.

- `create(true, menu_scale)` preserves the existing menu's 18 px base, 100/125/150% accessibility settings, spacious rounded buttons and scrollable pages.
- `create(false)` uses a compact 16 px base plus smaller style margins, applied to the actual world UI root. Existing action-specific minimum sizes, anchored panels and screen coordinates are unchanged; scaling the menu never magnifies the world HUD.
- `panel_box(horizontal, vertical, radius)` uses shared colors but preserves existing card-specific content margins. The profile, construction, reference guide, gather and atlas cards use this factory.
- `apply_primary(button)` centralizes the menu's emphasized action colors. Button interaction, focus ownership and command wiring remain unchanged.

Future visual design edits should start in this file, not in simulation scripts, and keep density separate from palette. Preserve text/background contrast and verify all states. Explicit heading sizes and functional labels remain with their owning panels. Default engine icons and scrollbars remain unchanged; no custom font, texture asset, or shader is introduced.

Verification on Godot 4.8 Linux:

- `tests/test_main_menu.gd`: existing full real-menu preference, saved-world, navigation and recovery regression passed.
- `tests/test_workbench_theme.gd`: 342 checks passed, including text contrast of at least 4.5:1, three menu pages at all three accessibility scales, available width and menu touch-target heights, actual reference-world compact and nonoverlapping HUD buttons, all five cards fitting 960×600, inherited dropdown popup style, and actual return to menu.
- `game/tests/verify_real_camera_gestures.gd`: all 38 checks passed with an actual imported plant selected by touch; the Build button opened without triggering camera selection, multitouch/panning/zoom and resource invariance retained.

These are host scene/layout/input checks, not physical-device screenshots, accessibility certification, native Android runtime validation or FPS evidence.
