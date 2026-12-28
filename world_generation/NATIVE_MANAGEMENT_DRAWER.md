# Native mobile management drawer

The original native canonical mode uses one authoritative OriginAI world. The
management drawer is a presentation-only control. Its three fixed categories
organize the actual existing actions rather than introducing a second simulation.

- **Residents:** visible native citizens, selected identity, health and native
  stock information, and voluntary travel suggestions. The resident list
  remains bounded by the existing native page.
- **Settlement:** native autonomy and camp reserve policies, existing visible
  site records, native stock/structure state, supply and construction proposals.
  No settlement, materials, workers or consent are invented by navigating.
- **Terrain:** explicit actual chunk query at the current camera location,
  native raw stock/capacity in game units, native travel cost and storm proxy.
  Flat terrain class visuals do not claim measured elevation or exact
  geological deposits.

The drawer is anchored below the complete live top toolbar, including any
future additional time-control row. It allows a clear central world view,
limits the right sidebar width, and keeps the active page scrollable and the
management tabs/Hide action fixed. Collapse releases the entire former sidebar
for camera gestures, leaving a single Manage button. Opening restores the
active page. The three tabs and primary controls have 48 logical-unit touch
heights; safe-area insets use the reported Android display safe area converted
to logical screen coordinates.

The compact status snapshot displays the actual completed native day, living
human count, visible resident records and visible sites. It never advances the
calendar. Periodic refresh is bounded to four inexpensive reads per second and
also occurs when opening or switching pages.

## Local evidence

The real Godot native scene was exercised at 720×480, 960×600, 1600×720 and
2400×1080 logical viewports with an enlarged top toolbar (176 logical units).
195 checks passed: actual tabs, collapse/reopen, accessible real terrain stocks,
no camera interference from GUI contacts, uncovered-world camera dragging,
authority hash stability through presentation-only actions, actual resident
selection and travel suggestion, and native settlement-policy toggles with
existing constraints. The original canonical gameplay suite also passed 72/72
with the exact matching human GLBs and checked OriginAI native bridge.

These are headless Linux layout, input and native simulation checks. Physical
Android display acceptance, safe-area validation and performance remain unverified.
