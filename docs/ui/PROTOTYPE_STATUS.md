# UI Prototype Status

**Status: PROTOTYPE. Not production-ready. Not approved for the game.**

Everything under `ui/prototypes/` is a design prototype. It exists to test layout and direction. It must be verified and optimised before any part of it is implemented in the OriginFall game.

## What the prototypes are

- `ui/prototypes/main_menu/index.html` is a single-file HTML page that uses three.js from a CDN. It runs in a browser only. It is not part of the Android app.
- The visual style is a first draft. It borrows structure from existing settlement games (logo on the left, stacked buttons, village scene). It is not yet a unique OriginFall identity, and that has to be designed before implementation.
- Placeholder actions use `alert()`. Settings are not saved. Load data is static.

## Why it cannot be used as is

1. **Not verified.** No browser, phone, or device test has been done. Layout, text sizing, input, and rendering are unknown.
2. **Performance not measured.** The 3D background has not been tested on a device with 3 GB RAM. It may be too heavy.
3. **Depends on a CDN.** A shipping game must work offline. The three.js prototype cannot ship as written.
4. **Style not final.** The look is not yet OriginFall's own. Visual identity needs its own design pass.
5. **Missing states.** Error, empty, loading, corrupt-save, low-memory, and low-storage states are not designed.

## Requirements before implementation

The game must run smoothly on devices with **Android 7.0 (API 24) and 3 GB RAM**. The UI is part of that budget. Nothing is approved for the game until all items below are met.

### Verification

- [ ] Opened and checked in landscape on a real device or emulator configured as Android 7 with 3 GB RAM.
- [ ] Layout checked at several screen sizes and at 100% and 200% text size. No overlap or clipped text.
- [ ] Every button, overlay, and setting checked for correct behaviour. No placeholders remain.
- [ ] Each error, empty, loading, and failure state is designed and tested (see `UI_PLAN.md` section 12).
- [ ] Accessibility checked: colour-blind palettes, reduced motion, screen-reader labels, touch-target size (48 dp).
- [ ] Localisation tested with the longest expected strings.

### Optimisation

- [ ] Frame time measured on a 3 GB device. Target frame rate and frame budget agreed and recorded.
- [ ] Memory measured for the menu and HUD alone and for a full session. Peak and steady-state figures recorded.
- [ ] Background scene reduced to a cost that meets the budget. Options include a static pre-rendered image, a flat map, or a lower-poly scene with fewer draw calls. Heavy effects such as shadows and post-processing are off by default on this tier.
- [ ] No CDN or network dependency. All assets bundled.
- [ ] Textures, fonts, and icons sized and compressed for the target.
- [ ] No allocation spikes during menu navigation or overlay opening.
- [ ] Memory-pressure handling tested (see `UI_PLAN.md` section 12.3).

### Design

- [ ] OriginFall visual identity designed, distinct from existing games. Current direction is not approved.
- [ ] Every screen and state reviewed against `UI_DECISIONS.md` (Android 7, 3 GB, landscape-first).

## What is not claimed

- No claim that the prototypes run on any device.
- No claim of performance numbers. None have been measured.
- No claim that the UI is production-ready.
- No claim of any Android build. The Android project has not been created or compiled.

## Next steps

1. Verify the main menu prototype in a browser and on a target device. Record the results in `UI_PROGRESS.md`.
2. Decide the OriginFall visual identity before further screen work.
3. Measure the performance of the chosen background approach on a 3 GB device.
4. Only then move a screen into the game, with its verification results attached.
