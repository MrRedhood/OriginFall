# OriginFall UI Decisions

This file records decisions that override `UI_PLAN.md` where they conflict. Where `UI_PLAN.md` says otherwise, follow this file.

## Confirmed decisions

| # | Topic | Decision | Overrides in `UI_PLAN.md` |
|---|---|---|---|
| D1 | Minimum Android version | Android 7.0 (API 24) | Section 2 (principle 1) and section 17 item 1, which both referred to "API 24 and later" as the target |
| D2 | Minimum RAM | 3 GB | Section 14 memory targets and section 12.3 low-memory thresholds should be measured against a 3 GB device |
| D3 | Orientation | Landscape-first. Portrait is not a supported layout. | Section 3 navigation, section 4 main menu layout, section 5 settings layout, section 7.3 toolbar placement ("above the toolbar in portrait"), section 10.1 asset panel layout, section 17 item 2 |
| D4 | Crash report sharing | Player may choose to share a crash report. Sharing is opt-in each time, never automatic. | Section 12.1 step 5 ("Nothing is uploaded without explicit consent") is compatible, but add the sharing flow described below |

## Consequences of these decisions

**Android 7 / API 24**
- The build target is API 24. Any API newer than 24 must be guarded at runtime, with a fallback that works on API 24.
- Test on an API 24 device or emulator before each release. The existing CI already uses API 24 native probes, so this matches the current project practice.
- Avoid Android libraries that require a newer minimum SDK, unless the feature has an API 24 fallback.

**3 GB RAM**
- Treat 3 GB as the ceiling for the whole app, not only the game. The OS and other background apps take part of it.
- Default graphics preset is Low on this tier. Medium and High should only be offered on devices that report more memory.
- Memory targets for the UI layer, cache sizes, and simulation working set must be measured on a real 3 GB device or an emulator configured to 3 GB, before release. Emulator results alone are not enough.
- Memory-pressure handling (section 12.3) is required, not optional.

**Landscape-first**
- The HUD layout is designed for landscape first: the top bar spans the top edge, the bottom toolbar spans the bottom edge, the selection and asset panels slide in from the right, and the minimap sits in a corner that does not overlap panels.
- Touch targets are still at least 48 dp. Landscape gives more horizontal space, so keep the most-used controls near the thumbs on both sides.
- Lock the orientation to landscape in the manifest. Do not rotate to portrait during gameplay. On the main menu and settings screens, landscape is also used.
- One-handed mode (section 5, Controls) should move controls toward the side of the device the player holds, in landscape.

**Crash report sharing**
- After a crash, the player is offered: "Share crash report" or "Not now." The default is "Not now."
- If shared, the bundle is created locally, then the player picks where it goes through the normal Android share sheet (for example, email, a file, or a support channel they choose). The app does not choose a destination.
- The bundle may include: app version, build number, device model, Android version, total RAM, free storage at the time, the last few log lines, the error category, and the frame-time and memory summary from the last few seconds.
- The bundle must not include: save-game contents, settlement names, player-chosen names, seed values unless the player explicitly adds them, or any account or device identifier.
- The player sees a preview of the bundle contents before sharing.
- Sharing is always manual. There is no background upload, no hidden telemetry, and no default-on option.
- Settings (section 5, Diagnostics) should include "Always show crash report option" so the player can review it again later, but still with manual sharing.

## Still open (from `UI_PLAN.md` section 17)

| # | Item | Status |
|---|---|---|
| 3 | Difficulty presets | Still open |
| 4 | Save export location and permission model | Still open. Must be compatible with Android 7 scoped storage behaviour. |
| 5 | Exact frame-time and memory budgets | Still open. Measure on a 3 GB Android 7 target first. |
| 6 | Person-level information shown in UI (section 7.6) | Still open |
| 7 | Crafting values, deposit rarity, survey rules | Owned by simulation catalogue and canon, not the UI |
| 8 | Crash report consent flow | Resolved: player-initiated sharing (D4) |

## Notes for implementation

- Where `UI_PLAN.md` mentions portrait, read it as landscape.
- The asset info panel (section 10) appears as a right-side panel in landscape. Its example layouts in the plan are text examples only, not exact visual layouts.
- Before phase 1 begins, confirm that the build tools in this repository can target API 24 and produce a landscape-locked activity.
