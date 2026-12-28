# Compatibility renderer budget and Android night diagnostics
Both the independent planet and canonical native local-world scenes currently use one directional light and no authored positional lights or decals in their active scene code. The project now makes the GLES scene specialization budget explicit: up to two positional lights of each supported type per surface, eight renderable positional lights, eight decals. These are render capacities, not simulation limits. Future night lamps and decals should be clustered, visibility-prioritized, or otherwise budgeted before raising these values. Directional sun and ambient sky remain unchanged.

Godot 4.8's Compatibility implementation generates the shader's per-object light-index limits and light/decal uniform-block sizes from these project settings. Reducing the default per-object value from 8 to 2 trims the three positional index arrays; positional/decal block capacities also fall (32→8 and 64→8 respectively). See [Godot 4.8 renderer initialization](https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/rasterizer_scene_gles3.cpp#L4232-L4295), [scene shader](https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/shaders/scene.glsl#L1261-L1290), and [project settings](https://docs.godotengine.org/en/4.8/classes/class_projectsettings.html#class-projectsettings-property-rendering-limits-opengl-max-lights-per-object). Uniform-block storage is separate from default fragment uniform vectors; lowering capacity is sensible memory headroom, not a guaranteed workaround for a broken driver.

## Actual problem and evidence
The previous Android API24 and API30 CI emulator used deprecated `swiftshader_indirect`. It emitted SceneShaderGLES3 fragment uniform-link failures. The API24 640×320 independent-world capture at the actual reference arrival 03:30 local had 59.0% exact-black pixels in its unobstructed 640×169 game-world crop. This is not plausible nighttime shading. [Godot upstream issue #109550](https://github.com/godotengine/godot/issues/109550) reports this exact diagnostic and the Godot maintainer attributes the default-settings case to an internal SwiftShader compiler problem; the issue also reports Android-emulator reproduction. Prefer a supported emulator backend such as ANGLE/swangle or lavapipe where available, per [Android Emulator GPU options](https://developer.android.com/studio/run/emulator-acceleration). A successful alternate renderer run validates the game on that emulator backend only, not every physical GPU or the faulty SwiftShader path.

Actual local Godot 4.8 Compatibility **OpenGL ES 3.2 Mesa llvmpipe** full-world render on the same seed/time/arrival: 25/25 chunks, 1,152 plant entities, eight rendered animal models. The center world crop had zero exact-black pixels and median luma 46.29/255, with real muted foliage/soil texture. The noon capture had bright terrain, unchanged geography. The fixture restored the original ecology state hash after comparison. No artificial night sun or material-emission workaround was applied.

In a controlled actual-renderer before/after of the same 25 reference terrain meshes, all nine captured images (initial, noon, midnight, three ambient and three fill-light diagnostic permutations) were pixel-identical after reducing the project caps. The diagnostic alternate light values were test only, not game changes. No physical Android FPS or driver fix is claimed from host testing.

## Reproduce
Headless config regression:
```sh
godot --headless --path world_generation --script res://game/tests/verify_compatibility_light_budget.gd
```
Actual render fixture (graphical X11/Wayland GLES display required; not headless):
```sh
ORIGINFALL_RENDER_QA_DIR=/path/to/existing/output-dir godot --display-driver x11 --rendering-driver opengl3_es --audio-driver Dummy --path world_generation --script res://character_qa/verify_compatibility_rendered_terrain.gd
```
The rendered diagnostic checks the reference woodland geometry and actual 03:30/noon lighting, nonblack material pixels and a clear night-to-day luminance difference. It may save the two actual rendered images if an output directory is provided. Android CI should still reject shader program failures and unreadable known-fixture captures; this host test cannot substitute for Android runtime graphics checks.
