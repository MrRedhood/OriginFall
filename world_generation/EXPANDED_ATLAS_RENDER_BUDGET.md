# Expanded atlas rendering budget

The independent world's expanded map is a fully opaque, full-window 2D atlas. Its existing visual backdrop covers every 3D pixel. Only in that mode, the map temporarily sets the actual viewport's disable_3d rendering flag. It records the exact prior setting and restores it on returning to split view, closing, actual viewpoint jump, hiding, resetting, and scene teardown. The split atlas and all native OriginAI scenes retain ordinary rendering. Background focus cancellation does not mutate map/owner state, and an externally disabled viewport remains disabled when the map releases its gate.

This does not stop the scene tree, simulation clock, animal/plant ecology, workshop, local terrain worker or chunk application. No texture, asset, save, cache, scene, or simulation authority is duplicated.

## Actual verification

Godot 4.8 Compatibility GLES3.2 on Linux Mesa llvmpipe, manually selected Performance/low graphics, a real 640×320 window with the same prepared 25-chunk independent world; 60 actual rendered frames each with/without the gate, 20 after real Close:

| Observation | Opaque atlas, hidden 3D drawn | Opaque atlas, hidden 3D skipped | Returned 3D world |
|---|---:|---:|---:|
| Draw calls (median) | 330 | 74 | 312 |
| Submitted primitives (median) | 96,136 | 8,652 | 94,204 |
| Software-frame interval median | 189.831 ms | 43.754 ms | 243.156 ms |

Draw submissions reduced 77.6%; submitted primitives reduced 91.0%. The complete visible expanded-map framebuffer matched byte-for-byte. Both PNG SHA-256 hashes: 5e71c0dfbf0a0abc912018a44501e5f14a480c587ecf68a5687f5735f9f0854d. Full ecology, workshop, atlas, environment, tick, all 25 chunk identities and stream revision were identical in the measured paused scenario. Actual Close restores visible 3D output and counters. Software frame intervals include renderer and host scheduling; no physical Android FPS claim.

The real headless map suite additionally verifies prior disabled state restoration, focus pause/resume, split/full transitions, exact map jump and scene exit; all 153 assertions pass, including completing a real in-game day with the expanded rendering gate active and completing the actual 25/25 asynchronous local terrain chunks after a real viewpoint jump while the expanded gate is active. Reproduce the graphical profile using tools/profile_expanded_atlas_rendering.gd in a real Godot graphical GLES context (optional MAP_RENDER_CAPTURE output directory); the ordinary headless regression is tests/verify_planet_overview_navigation.gd. Structured receipt: expanded-atlas-render.json.
