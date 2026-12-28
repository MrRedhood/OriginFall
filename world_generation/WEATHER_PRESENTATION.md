# Local weather readability

Weather is a **render-only** use of the already generated daily climate at the exact camera location. The existing solar direction, day/calendar, authoritative geographical terrain, weather/precipitation generation, inventory, plant/animal survival, ecology and game save ownership are not changed. The previous solar update used last-published life-focus climate, which can be stale when the camera moves; it now reuses the one existing bounded camera sample for sky and HUD. Existing throttled solar update remains. No additional world scan, particles, fog, postprocessing, textures, shaders, geometry, background process, or new runtime asset.

- Clear (including dry/frost/snow-covered surfaces without modeled cloud/rain) retains original solar direction, sun/ambient energy, color and blue/dark sky exactly.
- Rainy, snowing and actual storm conditions produce restrained, distinct overcast sky tint, adjusted ambient hue/intensity and appropriately subdued sun. Night remains dark with zero direct sun below the existing horizon. The storm flag retains the previous direct attenuation factor.
- The climate has no explicit cloud-cover or precipitation-phase field. Cloud appearance is a visual approximation from generated humidity, daily precipitation and actual storm flag. Snowy-day label infers cold precipitation; standing snow without modeled precipitation is not labelled snowfall. The daily rate is labelled mm/day, not claimed as instantaneous rain intensity. Wind speed/frost/drought/snow cover are from existing climate. Legacy missing climate shows Weather unavailable while preserving prior fallback lighting.
- Current conditions lead the existing bounded HUD status line; its separate full Status dialog retains all details if long. Performance uses the same existing cheap Environment/DirectionalLight scalar updates, not a new effect or heavier shader.

## Executed verification

Godot 4.8 headless actual reference-planet clear/rain/snow/storm sites and live camera Environment values: **123 assertions, zero failures**. Four actual location changes verified the new camera-local weather instead of the stale published life-focus climate, exact prior clear/noon/night equations, no weather rendering nodes created, same cheap Performance mode color, actual HUD daily rate, wind, and snow cover, correct frosty/drought/overcast/no-climate fallback. Exact ecology state hash, plants, construction and stock snapshots stayed unchanged before/after visual-only refresh, plus exact world atlas and environment hashes retained.

| Actual condition | Daily modeled precipitation | Actual scene sky |
|---|---:|---|
| Clear | 0.0 mm/day | #a1c3d1 |
| Rainy day | 6.5 mm/day | #91adbb |
| Snowy day | 5.7 mm/day | #a9c2cd |
| Storm | 19.7 mm/day | #697c88 |

Existing solar QA passed; existing actual environment generation/seed/geography regression reported zero failures, including original atlas SHA and different deterministic seeded world; existing actual four-size 609 HUD/control/layout checks all passed. The QA palette swatches are actual recorded Environment property values visualized as swatches, not a Godot display screenshot. Actual physical Android rendering/visual quality/FPS unverified.

**Later optional effects:** the pure solar/weather calculation above stays unchanged. Balanced/Detail can now apply a bounded precipitation draw batch and depth fog; Detail enables native Compatibility glow. Performance retains the original scalar-only behavior. See `WORLD_EFFECTS.md` for limitations and new exact-shader testing.
