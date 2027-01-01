# Compact settlement HUD (physical screen feedback)

Independent/V2 city mode only; legacy world HUD and all game authorities unchanged. Original city artwork and colors remain, with discrete header controls and a compact population/date/weather chip rather than full-width blank chrome. The map is icon-only with its full action tooltip. Stock rail maintains whole group names and current exact quantities, uses a physical 48px tap floor and scrolls vertically. The bottom dock spans only its measured content where it fits and offers previous/next paging buttons on narrower screens; ordinary horizontal drag remains enabled. Maroon urgent event state and the real event dialog retain original callbacks. Performance overlay stays closed until explicitly opened, with a compact Stats toggle and retained sampling/counters.

Godot 4.8 HUD-only actual-control harness uses the production catalog, real stock/category callbacks, real GUI pointer input (no direct pressed emits for tested actions), and explicit 0.75 canvas scaling. The test fixture provides exact stock data and UI callbacks; it is not a full settlement save or physical Android hardware certification.

Measured physical geometry and 59/59 passing assertions:
- 640×320: header stats chip 252.8×48px; stock rail 91.2×162.4px; category scroll area 531.2×52px, explicit paging controls usable; event button 128×48.8px; Stats toggle 48×48px.
- 1600×720: stats chip 254.8×48px; stock rail 96.3×545.4px; entire centered category dock 1135.2×57px, no paging controls necessary; event 288.1×49.8px; Stats toggle 48.6×48.6px.

All tested header actions, stock and event geometry remain bounded and disjoint. A real click opens Timber inventory with exact 54 branches + 18 logs; physical next/previous buttons advance and return; actual category callback receives Homes. Benchmark panel stays closed. Manual physical Android rendering, landscape notch, and dense real settlement panel interaction still need the device build verification.

Run:
```
godot --headless --path world_generation --script res://game/tests/verify_compact_city_hud.gd
```
