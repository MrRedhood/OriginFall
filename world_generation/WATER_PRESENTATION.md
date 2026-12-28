# Mobile water presentation

Existing deterministic water surface triangles, terrain, river/lake/ocean placement, geographical names, quantities, ecological state, resource use and construction site suitability are unchanged. Balanced and Detail graphics profiles select one shared render-only opaque shader. Performance retains the exact prior StandardMaterial3D (vertex colors, white, roughness 0.24, cull disabled). Existing water mesh holders and physics remain authoritative; quality changes only swap a material on loaded chunks, once per preference event. No per-frame CPU traversal, extra geometry, textures, transparency, screen-reflection reads, physics, extra buffers or external dependencies.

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
