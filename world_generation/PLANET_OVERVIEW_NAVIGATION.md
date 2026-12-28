# Independent planet overview navigation

The existing 1000×500 equal-area environment atlas is now a browsable map rather than a static press-to-teleport image. It uses the same single ImageTexture; a one-sample CanvasItem shader remaps UVs with longitude wrapping, bounded latitude and 1–8× magnification. The visual magnification does not add geography resolution, generate chunks or pretend to load detail elsewhere on the planet.

## Player interaction

- Open Map to see the overview and the named geography registry side by side. The gold marker is the actual current local camera focus.
- Drag with one finger or mouse, pinch with two fingers, or use the ordinary zoom buttons. Magnification preserves the map point under the gesture subject to polar boundaries.
- Expand to the full available safe-area map, with a plain modal backdrop blocking the underlying HUD. Zoom, Here (recenter current viewpoint), Features (restore the named list) and Close remain accessible; close does not move the camera.
- A single released tap proposes a viewpoint jump. The original scene owner performs the same guarded camera rebase/local chunk-stream operation. Touch motion, pinch, a second contact elsewhere, cancellation, map-only presentation and ordinary browsing do not request a jump.
- Named-feature lookup continues using the existing stable source ID, world seed and catalog-revision receipt. It preserves exact double-precision source coordinates.
- At narrow viewport widths the named geography browser uses a scrollable body, fixed close heading, combining search/category controls, and physical touch-scaled paging/filter targets. Its heading and disclaimer explicitly distinguish this generated Developer atlas from known player discoveries or owned resources.

## Technical boundary

The atlas is equal-area in latitude: map u wraps longitude; y is (1-sin(latitude))/2, so inverse latitude uses asin(1-2*y), not linear latitude. Hover/pan/pinch update only two shader uniforms and a tiny marker; there is no second copy, new viewport, memory cache, background worker, simulation authority, save-schema change or all-world mesh allocation. The native OriginAI regional map is unaffected. Atlas source cells are inherently coarse at this planet scale; the existing local view remains the detailed terrain renderer.

## Actual validation

Godot 4.8 host actual scene: 135/135 assertions (including 63 exact equal-area cell-center round trips, antimeridian and both polar limits, real physical mouse and touch input at 640×320 and 1600×720, pinch and pan, exact source cell after one released tap, no mutation of atlas/environment/workshop/clock/stream while browsing, expanded modal close, one retained texture RID, exact named feature coordinates, distinct touch sizes and scroll-accessible paging). Standalone atlas registry 78,197/78,197. Rebased independent HUD 751/751, exact real atlas bridge 5/5 and settlement Needs queue 126/126 before the atlas drawer-only follow-up. Final drawer regressions and graphical captures are separate receipts. Graphical results are Linux Mesa GLES llvmpipe, not physical Android FPS.
