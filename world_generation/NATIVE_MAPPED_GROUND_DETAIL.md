# Mapped native close terrain optics

## Source and scope

The mapped local world uses conservative native terrain classes and the exact verified spherical source. This patch changes only close optical appearance on fully/partially valid dry mapped terrain in the explicit Detail profile, not the standalone independent planet, authoritative local terrain, pathfinding, resources, generation, or resident meshes. Existing ordinary native mode and mapped Performance/Balanced shader paths retain prior math.

In the verified generated local source and existing 16km checked-source expansion fixtures, no genuine water surface was rendered. An actual shore expansion contained 2,293 wet source cell centers, all inside five conservative mixed/Unmapped chunks; the other eleven outer chunks were fully forest. The verified fixed expansion contained sixteen outer forest chunks. It would be incorrect to paint a river, water level, shoreline or traverse a blocked mixed cell on the basis of these samples. This pass deliberately does not invent these things or change dry/wet eligibility. Genuine mapped water-surface rendering is a separate source-support task.

The prior ground looked blurred at the 8m citizen inspection and 24m near-settlement camera despite the existing third Detail texture lookup. The patch reuses the very same original mipmapped texture and that third fetch, with fixed two-metre, diagonally rotated periodic coordinates. The existing medium band modulates optical litter contrast without dependent UV sampling. Its integer repeat phase remains consistent across the existing 720m signed chunk phase. The source dry vertex color, soil-moisture estimate and source slope still determine the actual palette. Close optical mottling is now more earthy and varied, with restrained normal variation and the existing mapped moisture/roughness model untouched. It is not photogrammetry, new plant species/soil inventory, actual individually rendered leaves, geometry, or a physics alteration.

A smooth distance fade from 35m to 220m measured per fragment removes the additional near treatment before wide settlement/overview range. Fully valid dry Detail vertices use direct actual source palette rather than algebraically equivalent class interpolation at weight 1; this prevents label-dependent float-rounding seams. Unsupported/masked palette stays conservative; wet class shader and all ordinary mode behavior retain the previous material paths. No shader uniforms, textures, texture fetches, geometry, loaded chunks, actors, shadow passes, or extra draw calls were added; the optional high profile has a few additional ALU operations. Physical Android GPU latency/FPS remains unverified.

## Verification

Both matched actual host scenes use Godot 4.8 Compatibility OpenGL ES 3.2 Mesa llvmpipe, 1280x720, the exact same native release and actual generated source seed42891, the same camera/cell focus and graphics profile. The final optimized capture constrained Mesa software rendering to two threads; the earlier baseline used the default host worker setting. Whole-image exact low/Balanced matches demonstrate that the setting did not affect those rendered pixels. The controlled same-process optical fixture is the exact shader A/B comparison. The prior visual-only source is the exact existing shader with SHA256 `79c698b536fae8ef360c7c5160c1feb8f3d359117ff1a6d0eecc423e4b7a0276`. Native receipt hash for matched day0 views: `74a2040fda43160446b8213fcfb9a3e7deb5b96fe543ad02c1e2ad907bf058f6`.

Actual geometry/source regression separately checks the exact dry packed palette (2,401 vertices, no unsupported samples), original shared mesh edges/triangles, source digest and native hash, source checkpoint revalidation, no extra uniforms, and resident nodes unchanged across quality settings. Exact final simplified shader: mapped surface **5,253/5,253**, native chunk streaming **295/295**, controlled actual GLES optics **15/15**. Broader code/geometry-equivalent intermediate shader regressions in the same locked native stage: relief/movement **19,293/19,293**, mapped woodland **189,269/189,269**, actual native weather **107/107**, all passed. The final simplification changed only fragment texture/ALU math, not any authoritative data or geometry. The final exact actual gameplay capture verifies the same native state hash, draw counts and resident tile count.

For a controlled real graphical fixture, the identical two-tile actual source mesh is tested with different artificial dry class labels (not a claim that those labels coexist at this source). This isolates class-seam color mathematics. With the prior shader provided via `OLD_GROUND_SHADER`, the same fixture also captures previous/current pixel equality in ordinary levels 0/1/2 and mapped levels 4/5, and confirms changed visible near-detail pixels in mapped level 6. Distinct camera poses do not move the texture coordinates or source physics. The actual scene capture additionally checks wide and close profile draw/triangle counts.

## Matched scene results

All nine pairs kept exact draw calls, visible triangle count, four resident chunk nodes and authoritative native state hash. Four Performance/Balanced captures are whole-image byte-identical in RGB. The 900m Detail capture differs in only 6 pixels by one RGB code unit (maximum 1); no visible material change at overview range. The final near captures were visually reviewed; an earlier excessive swirl draft and an initial class-rounding seam diagnostic were rejected before locking the final shader. A later simplification removed dependent UV lookup and extra color-space conversion/roughness work while retaining meaningful visible detail. No claim of literal photorealistic grass or invented subcell plant placement.

| Profile | Camera | Draw calls (both) | Visible triangles (both) | Pixels with RGB difference >1 |
|---|---:|---:|---:|---:|
| high | 8m | 6 | 46,100 | 662,877 |
| high | 24m | 6 | 46,100 | 609,326 |
| high | 80m | 6 | 46,004 | 503,459 |
| high | 220m | 8 | 62,732 | 231,529 |
| high | 900m | 14 | 20,794 | 0 |
| balanced | 24m | 6 | 30,944 | 0 |
| balanced | 220m | 8 | 40,172 | 0 |
| low | 24m | 6 | 6,824 | 0 |
| low | 220m | 8 | 10,472 | 0 |

The controlled 640x360 software-only fixture reports actual alternating frame intervals, but those measurements vary significantly because concurrent native/build jobs compete on a nine-core host (observed load average about 22). An earlier higher-cost optical draft observed prior 46.7/48.9ms vs draft 74.3/67.0ms; the simplified final shader observed prior 75.2/148.6ms versus current 144.2/70.5ms. These unstable intervals are recorded as diagnostic receipts, not as a reliable performance regression or speedup estimate; no physical GPU or phone timing was measured. The candidate removes dependent sampling and additional color-space/roughness work by design, keeps the existing optional Detail fetch count, and preserves the verified Low/Balanced pixels and draw budgets.

## Reproduce

1. Use the existing verified native runtime and actual imported assets. Run `godot --headless --path world_generation --script character_qa/verify_native_mapped_surface.gd`, `verify_native_geographic_relief.gd`, `verify_native_chunk_stream.gd`, `verify_native_mapped_woodland.gd`, and `verify_native_weather_scene.gd` (actual additive weather bridge if included).
2. With a true graphics backend and `GROUND_RENDER` set to an existing output directory, run `character_qa/render_native_mapped_ground_detail.gd`. Uses actual generated seed42891 by default; `GROUND_SEED` can override, `GROUND_MAPPED=0` selects ordinary native mode. Match old and new shader on the same native bridge and runtime stage for visual comparisons.
3. With a true graphics backend, run `character_qa/verify_native_ground_detail_optics.gd`. Optional `GROUND_OPTICAL_RENDER` saves captures in an existing directory; `OLD_GROUND_SHADER` points to a local file with the exact prior revision above and enables additional matched-pixel tests. No fabricated main-world sample is created; artificial label changes are optical fixture-only. The reported software graphics frame interval is a rough host observation, not a device or GPU performance characterization.
4. Do not extend this optical recipe to unsupported mixed-cell water or assume actual leaf biomass. Preserve conservative native source maps and authoritative positions; keep near-only grade on the explicit Detail profile.
