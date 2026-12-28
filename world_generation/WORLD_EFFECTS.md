# Local atmosphere, water reflection and precipitation

Godot 4.8's established OpenGL Compatibility (GLES3) renderer is retained for the Android 7 target. No changes to world generation, weather simulation, resource quantities, ecology, game time, save state, OriginAI, or gameplay.

| Effect | Performance | Balanced | Detail |
|---|---|---|---|
| Native exponential depth fog | off | yes | yes |
| Native color grading | off | yes | yes |
| Actual local rain/snow particles | off | at most 210 | at most 420 |
| Analytic sky reflection + direct solar water glints | original static water | yes | stronger |
| Native Compatibility glow | off | off | on |

Fog is distance-based atmospheric haze matching actual camera-local sky color, cloud/precipitation and storm state; lighter when dry, denser in storms. A restrained color grade preserves the existing day/night solar lighting while mildly enriching daytime colors. Detail enables Godot's native Compatibility highlight glow. Emission from reflected sunlight follows the existing actual local sun direction, light energy and view/perturbed surface normal; it is zero when direct sunlight is absent. Sea-ice palette suppresses wave motion, reflections and glints. Built-in Compatibility glow is simpler than Forward+ glow; no renderer switch or unsupported effect flags.

Precipitation has exactly one camera-local MultiMesh draw batch, allocated lazily only when attempted for a precipitating site. Its bounded custom AABB encloses GPU-animated quads. It uses actual modeled precipitation (mm/day), phase from the existing solar/weather presentation, wind speed and bearing. It appears only at >=0.1 mm/day; snow uses distinct visible small flakes rather than rain streaks. Standing snow, frost, high humidity, drought or a storm flag alone do not manufacture precipitation. No particle collision, rainfall measurement, or physics claim. The same shared shader/mesh batch is reused, with 0 visible instances in dry periods and immediate clearing on location or profile reset. GPU animation time is presentation-only and does not advance any game clocks. No scene copy, new world scans, texture samples in the water shader, full-world buffers or asset dependencies.

## Honest rendering boundaries

- **True planar reflections of surrounding geometry are not implemented.** Existing water meshes include varying elevations and corners that follow dry land where wet triangles meet banks. A planar camera capture would need a selected valid plane, correct mirrored camera projection and clipping of all below-plane surfaces (including imported materials), plus reflection-layer exclusions to avoid recursion. A potential bounded high-only implementation should first verify those requirements against actual shoreline/flat water fixtures, one low-resolution shared-world capture and device timings. Current analytic reflections show the sky/sun only, not trees or buildings.
- **True volumetric PBR fog is not implemented.** Godot 4.8 native volumetric fog requires Forward+; neither Mobile nor Compatibility supports it. Current native exponential depth fog is atmospheric haze, not 3D froxel scattering, light shafts, or localized volumetric clouds. Renderer migration requires separate device compatibility/performance testing.
- Physical Android rendering, bloom/color-grade appearance and FPS remain unverified. No FPS increase was inferred from host tests. The exact new shader programs were tested via standalone GLES expressions with neutral light/camera, not Godot graphical rendering; Xorg virtual display startup failed because local sockets could not be established in this environment.

## Actual verification

- Godot 4.8 headless `tests/verify_world_effects.gd`: 151 checks, zero failures, actual source globe fixtures clear, snow cover, rain, snow, storm and snowstorm. Dry and standing snow zero visible instances; snow/rain distinction, profile bounds, high-only glow, profile/jump immediate reset, night sun glint zero, actual sampled climate unchanged and authoritative atlas/environment hashes unchanged.
- Existing Godot headless `tests/verify_water_surface.gd`: 30 checks, zero failures, actual lake/river/ocean/sea ice. Geometry arrays and authoritative sample/hashes identical; actual low static water material unchanged.
- Existing Godot headless `tests/verify_quality.gd`: 87/87; 15 real profile/cap combinations, unchanged clock.
- Real Mesa llvmpipe OpenGL ES 3.2 compilation/link/raster of the exact precipitation shader expressions: 997 rain pixels/388 snow pixels different from the dry fixture at t=0; animation changes 1971/783 pixels at 1s; dry frame identical. The synthetic camera fixture is not a game screenshot.
- Same independent exact-water shader GLES harness on actual generated meshes: analytic sky/glint additions changed 159392 lake, 97891 river, 159392 ocean and 0 sea-ice pixels; original wave animation checks still passed. The original static and distant-fade wave tests run with reflection uniforms disabled, as baseline.
- Native fog/bloom/grading and Godot integration properties were verified headlessly; their actual device presentation/latency need Android rendering validation.

Standalone GLES reproduction (developer-only Python, NumPy, Pillow, Mesa EGL; not Android runtime):

```sh
WEATHER_QA_DIR=/tmp/weather_qa python tests/verify_weather_particles_gles.py
WATER_QA_JSON=/tmp/actual_water_mesh.json godot --headless --path . --script res://tests/verify_water_surface.gd
WATER_QA_JSON=/tmp/actual_water_mesh.json WATER_QA_DIR=/tmp/water_qa python tests/verify_water_surface_gles.py
```

Primary engine reference: [Godot 4.8 Environment](https://docs.godotengine.org/en/4.8/classes/class_environment.html).
