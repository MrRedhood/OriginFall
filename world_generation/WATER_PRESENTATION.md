# Mobile water presentation

Existing deterministic water surface triangles, terrain, river/lake/ocean placement, geographical names, quantities, ecological state, resource use and construction site suitability are unchanged. Balanced and Detail graphics profiles select one shared render-only opaque shader. Performance retains the exact prior StandardMaterial3D (vertex colors, white, roughness 0.24, cull disabled). Existing water mesh holders and physics remain authoritative; quality changes only swap a material on loaded chunks, once per preference event. No per-frame CPU traversal, extra geometry, textures, transparency, screen-reflection reads, physics, independent buffers or external dependencies. One packed UV2 attribute now supplies render-only depth and wet-corner metadata.

The shader subtly modulates authored vertex color, roughness and shading normals with two broad intersecting sine wavelets in world-space coordinates. The wave coordinates remain continuous across adjacent streamed chunks. The detail fades from 85m to 500m view distance; the existing pale cyan sea-ice palette suppresses the detail. This is generic decorative water movement, not hydrological flow, wind-driven wave physics or foam. Static Performance mode bypasses the shader entirely. No device FPS claim.

## Verification
Godot 4.8 headless actual world tests: 30 assertions, zero failures across actual named-lake, river-route, ocean and sea-ice fixtures. Tested original water material in Performance mode, shared shader assignment on Balanced/Detail, actual Mesh resource and full surface arrays unchanged after switches, same pure prepared chunk data and authoritative sample after swaps, invalid preference unchanged, exact atlas and environment hashes unchanged. Headless uses the dummy display and is not proof of a Godot graphical renderer.

Actual offscreen llvmpipe GLES 3.2 hard validation: the Python harness executes the exact vertex and fragment expressions exported from the Godot shader on the actual Godot-generated water mesh positions, colors and normals, with identical geometry/camera per comparison and simplified neutral test lighting. Shader compile and link succeeded. At time 0 and 3 seconds, the number of differently rendered pixels was 156,597 freshwater-lake, 96,210 river, 156,529 ocean, and 0 sea-ice. Maximum per-channel time difference was 19/19/16/0 (8-bit). Static frames remain exactly identical across time; >500m detail fades to the baseline within one 8-bit channel quantization step. Actual raster comparison `verification/overnight/water_comparison_gles.jpg` was visually inspected. This is not a Godot screenshot nor a physical Android benchmark; actual Android/Godot display rendering and GPU timing remain to be confirmed.

Reproduce from `world_generation/`:

```sh
WATER_QA_JSON=/tmp/actual_water_mesh.json godot --headless --path . --script res://tests/verify_water_surface.gd
WATER_QA_JSON=/tmp/actual_water_mesh.json WATER_QA_DIR=/tmp/water_qa python tests/verify_water_surface_gles.py
```

The second command requires developer-only Python NumPy/Pillow and a Mesa EGL/GLES3 installation; these are **not** runtime Android dependencies.

**Later optional effects:** Balanced/Detail now also use an analytic sky/sun reflection on liquid water, still with no screen-texture or scene capture. This is not a true planar reflection of surrounding geometry. Existing baseline wave tests and new GLES reflection raster evidence are documented in `WORLD_EFFECTS.md`.


## Actual sampled shore readability

Water triangles now carry a small UV2 pair derived exclusively from their
already-sampled corner height and wet/dry state: depth clamped over six
metres and wetness (zero or one at the source corner). This adds eight raw
bytes per existing water vertex (before driver-specific storage), without
new samples, triangles, coordinates, colors, separate shore meshes or
hydrology. The 500km positive-edge clipping path preserves that exact
metadata order. Balanced and Detail use the interpolation to give shallow
liquid a restrained mineral/teal tint and soft bank highlight, attenuated by
the existing distance fade and ice-palette check; this is an opaque aesthetic
approximation, not visible submerged terrain or physical foam. Performance
still uses the exact original static StandardMaterial3D.

The actual seeded V3 source check passed 30/30: 3,413 wet vertices and 175
dry-corner edge vertices, including 562 shallow and 1,975 deep, with original
terrain/environment authority hashes and all existing water surface
positions/colors preserved. The legacy fixture's optional GLES export now
includes the actual interpolated metadata alongside the original vertices
and normals. No physical-device performance claim.

The matched real Godot display-render source fixture also passed 44/44
(including the actual before/after river/bank low and Balanced pairs).
The legacy named lake/river/ocean/ice headless fixture passed 42/42 with
the extra depth/wetness attribute. Low water remains the original static
material. River edge geometry was intentionally not reshaped.

Updated offscreen GLES 3.2 translator: exact shader expressions, actual
source mesh positions/colors/normals/new UV2 metadata. Four fixture
comparisons compile and pass the existing static-time, distant fade,
ice-invariance and analytic reflection checks. Time-changing pixels:
156,597 lake, 95,978 river, 156,529 ocean, zero ice; maximum channel
change 19/19/16/0. This is separate from the actual Godot display render,
and neither is a physical Android benchmark.

## V3 presentation-only shoreline contours

The separate 500 km shoreline contour pass retains the original authoritative
water triangle arrays, corner conditions, colors, environmental queries and
existing surface samples. Fully wet and fully dry cells retain their original
appearance. Mixed cells use their already-sampled center and corners to
interpolate wet/dry crossings on the physical cell edges and triangulate only
the visible wet part. This avoids the coarser regular sawtooth outline, without
changing hydrology, build suitability, collision, resources or floating
vegetation. The partial positive world boundary keeps its original clipped
water mesh; adjacent interior chunks share exact crossing coordinates.

The visual mesh is a single surface and does not introduce an additional
render pass. Sparse patches are bounded by mixed cells; no full second copy
of source vertex arrays is retained. On the seeded nine-chunk river fixture,
original water geometry kept 1,068 triangles and the presentation mesh used
1,566 (+498); 158 mixed-cell patches and 850 crossings required 71,280 raw
temporary attribute bytes, with 53,784 additional raw displayed attribute
bytes (not total container/driver allocation). Six shared chunk seams match
exactly. Headless source and seam checks passed 371/371. Matched real Godot
Compatibility rendering passed 379/379 and compared the same camera in
Performance and Balanced before/after; both rendered smoother shorelines.
The visual-only change is not a device FPS or RAM benchmark.
