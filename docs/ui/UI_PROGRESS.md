# OriginFall UI Progress

Last updated: 2026-12-28

This log records what has been created for the OriginFall UI, what each item does, and how far it has been verified. Status words follow the same scale used in `UI_PLAN.md`: Not implemented, In progress, Partially implemented, Implemented but unverified, Implemented and verified, Blocked, Deferred.

**Important:** nothing here runs in the shipping Android app yet. The prototypes are for design review only. Any result marked "unverified" has not been opened in a browser or on a device.

## Decisions in force

See `UI_DECISIONS.md`. Summary: Android 7.0 (API 24) minimum, 3 GB RAM target, landscape-first, crash reports shared only when the player chooses.

## Log

### 2026-12-28 — Main menu prototype

| Item | Location | Status | What it does |
|---|---|---|---|
| Main menu test prototype | `ui/prototypes/main_menu/index.html` | Implemented but unverified | Single-file HTML with three.js (r128, loaded from cdnjs). Landscape layout, title block, and six menu buttons. |
| Continue button state | same file | Implemented but unverified | Disabled with the message "No valid save found" when the test toggle says no save exists. |
| New Settlement | same file | Implemented but unverified | Placeholder. Shows an alert; will start the founder introduction in the real game. |
| Load Game overlay | same file | Implemented but unverified | Static list with a Valid slot, an Empty slot (disabled Load), and an Autosave slot. Real data comes from the save system later. |
| Settings overlay | same file | Implemented but unverified | Graphics preset, frame cap, text size, reduced motion, music and effects volume. Text size changes the root font size. Settings are not saved yet. |
| Credits overlay | same file | Implemented but unverified | Static text with a test version string. |
| Escape and outside-tap to close | same file | Implemented but unverified | Closes any open overlay. |
| Background scene | same file | Implemented but unverified | Procedural low-poly village, river, trees, stockpile. Original geometry, no copied assets. Camera drifts slowly. |
| Reduced motion | same file | Implemented but unverified | Turning on "Reduced motion" stops camera drift. |
| Test controls | same file | Test-only | Checkboxes that simulate save presence and camera drift. Must be removed or hidden in any shipping build. |
| Language button | same file | Placeholder | Shows an alert. No localisation yet. |

#### Known gaps and risks in this prototype

- Not opened in a browser or on a phone yet. Layout, font sizing, and performance are untested.
- Uses `alert()` for placeholder actions. Acceptable for a prototype only.
- Settings and text-size changes are not persisted.
- The 3D scene is not measured for performance. On a 3 GB Android 7 device it may be too heavy. Measurement is required before this design is used.
- Uses a CDN-hosted three.js. The shipping app must bundle its own renderer or use the native engine; a CDN is not acceptable for an offline game.
- Fonts are system fonts with no licensed font included.

#### Not started yet

- Real Android implementation (Activity, manifest with landscape lock, API 24 build).
- Settings persistence.
- Real save index read from the engine.
- Localisation.
- Accessibility pass (screen-reader labels, focus order on Android).
- HUD prototype (the next planned screen).
- Build menu, tools menu, and asset info panel prototypes.

## Next steps

1. Open `ui/prototypes/main_menu/index.html` in a browser, check the layout in landscape, and record what looks wrong.
2. Decide on the HUD prototype.
3. When an Android build environment is available, convert the approved main menu into the native Android app skeleton.
