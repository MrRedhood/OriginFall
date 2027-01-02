# Procedural terrain presentation

The terrain previously used a uniform rough, vertex-coloured StandardMaterial.
The surface now has one shared spatial PBR material, which reads the existing
biome colour, slope normal and sampled ground conditions. This is a rendering
change, not a new planet-generation algorithm.

* Each existing sampled ground vertex retains its exact height, palette, index
  topology and water behavior. A packed UV2 stores snow cover (0–2 m scaled to
  0–1) and moisture from the same already-computed sample. This adds 8 bytes per
  vertex (~57 KiB for 25 chunks before driver-specific storage); no new sample,
  object, collision, seed, resource, climate or ecology state is added in the
  Performance/Balanced geometry path.
* One original 256×256 periodic RGB packed texture holds broad patch, mineral/
  leaf-litter grain and fine relief signals. It can be regenerated using
  `python3 tools/generate_terrain_detail.py` (Pillow, development only).
  Mipmaps are generated once when the shared material is created, if the asset
  import does not already provide them. RGB8 + full mip chain uses about 256
  KiB raw (driver allocation may differ); no per-chunk texture allocation.
* Across local chunks the texture uses the same world-metre position and
  seed-dependent bounded texture phase. A map jump/rebase derives a new phase
  from the new geographic anchor deterministically. This is a cosmetic local
  appearance and does not promise exact sub-metre continuity between different
  geographic anchor frames; no save field is involved.
* Performance uses one filtered texture lookup. Balanced uses two, Detail three
  plus stronger near-pixel bump approximation. Mipmap filtering and a 100–450 m
  distance fade reduce aliasing and close-up detail cost. All profiles retain
  the same authoritative source geography; Performance and Balanced retain the
  original 8 m mesh. Detail optionally streams the 4 m near mesh below. No
  artificial shader displacement or GPU tessellation.
* Green surfaces have subtle patchy exposed loam/litter; warm dry surfaces use
  elongated mineral texture; steep surfaces take a slightly rockier tone; snow
  maintains the sampled pale palette and subtle drift/readable granular detail.
  The original climate controls snow and moisture. These are material
  approximations, not an additional soil simulation.
* Uses Godot Compatibility's ordinary Burley diffuse, Schlick GGX specular,
  per-pixel roughness (0.75–0.99), nonmetallic material and subtle derivative
  normal perturbation. No extra lighting, false night sunlight, depth-screen
  reads, reflection pass, high-poly ground, or heavyweight effects required.

## High-tier, genuinely finer local geometry

* Detail only: up to nine chunks in the camera's 3×3 neighbourhood use 4 m
  actual source sampling (1,089 vertices, 2,048 triangles per mesh). The
  other 16 remain 8 m (289 vertices, 512 triangles). Worst-case visible
  terrain is 26,624 triangles, versus 12,800 before; all wet coarse or
  newly sampled wet chunks remain original to prevent mismatched water surfaces.
* Existing even coarse vertices, color, snow/moisture metadata are copied
  exactly. Odd border vertices are exact linear midpoints of retained 8 m
  edges and their normals interpolate the retained coarse mesh normals.
  This matches fine geometry to coarse neighbors without position cracks.
  Internal odd sites are actual existing world samples; no invented dents,
  collision changes, shoreline changes, plants or duplicate resource stocks.
* Reuses the existing single chunk preparation worker, prioritizing normal
  chunk streaming before fine detail. Applies at most one completed mesh per
  rendered frame. The original coarse mesh is retained for immediate quality
  downgrade; high meshes are released immediately when the focus leaves their
  3×3 ring. A stale anchor result is ignored. Terrain input arrays/normal data
  are retained only for bounded dry loaded chunks (under ~0.5 MiB raw for all
  25), while fine meshes are bounded separately to nine. Low/medium never
  request fine meshes. Frame observation waits for outstanding detail work.
* 3,684/3,684 actual Godot checks passed, including wet fallback, exact
  source and coarse edge geometry and shading, live high ring, evictions,
  quality changes and preserved ecology/plants/production/construction.
  The three tested snow/woodland/desert patches had 689–698 interior points
  with actual additional relief, maximum 5–5.9 cm from the old linear
  interpolation. This is real higher-resolution surface sampling, not
  exaggerated terrain height. Host dry detailed preparation took 57–66 ms
  on the worker, each high mesh commit ~1.9–2.1 ms; nine appeared in ~717 ms
  after switching to Detail and the maximum observed main-thread apply
  was 2 ms (one run, not an Android performance guarantee).
  Run with `godot --headless --path . -s game/tests/verify_terrain_geometry.gd`.

## Android export staging

The original procedural texture is explicitly included by the strict staging
allowlist as a single 256×256 RGB8 PNG of no more than 192 KiB. No arbitrary art
directories are added. Tested actual from-staged run with 178 exact GLBs,
17 icon atlases, 151 runtime files. Terrain texture: 109,849 bytes,
SHA-256 `3eafbfa6c92e9e99882cb543227eadbf6c353f1668de907d42b0dc08782bf185`.
This proves the source stage, not a physical Android APK run.

## Verification

`godot --headless --path . -s game/tests/verify_terrain_surface.gd` passed
952/952 checks in Godot 4.8, on actual generated snow (−11.8°C, 3 m snow),
woodland (10.9°C), and desert (16.3°C). Tested exact sampled vertex heights/
palette/metadata, dereferenced mesh triangles, 289 vertices/512 faces per chunk,
seam, bounded deterministic seed phase, same mipmapped texture and profile
switches, zero direct night sun, and unchanged authoritative atlas/environment
hashes. The existing real preview weather test passed 123/123, including
actual camera-local clear/rain/snow/storm and exact owner snapshots.

Optional GLES3 diagnostic:
```sh
export TERRAIN_QA_DIR=/tmp/terrain-qa
godot --headless --path . -s game/tests/verify_terrain_surface.gd
python3 game/tests/verify_terrain_surface_gles.py
```
This exports actual generated mesh arrays and uses the exact terrain
shader fragment equations, extracted at test time, in a surfaceless OpenGL ES
3.2 llvmpipe renderer. Its approximate neutral diffuse lighting is identical
between prior and current material, using actual sampled solar times/colours.
The result is a before/after ground-material diagnostic with 25 meshes per
view, not a Godot full gameplay screenshot, GPU/physical device benchmark, or
claim of Android FPS. The direct GLSL test caught a GLSL-reserved identifier
(`patch`), which has been repaired. No full window could open under this
host's restricted Xorg socket environment. Real physical-device quality and
performance are still to be assessed.

## V3 organic settlement valley polish

The original sampled 500km settlement terrain keeps its actual palette,
positions, slopes, mesh topology, resource distribution and authored natural
assets. Performance uses the same single 256px packed texture lookup at a
24m repeat (previously 48m) for clearer near-ground mineral/litter variation.
Balanced uses its existing 48m broad texture and restores the 8m near-detail
sample previously skipped on stylized V3 valleys; the optional derivative
normal perturbation remains high-tier-only for this valley material.
The 24m and 48m wavelengths both divide the existing 720m bounded virtual
rebase phase. Subtle warm grass-tip and exposed-loam variation respond to the
original vertex palette, slope and snow/moisture data. There is no new asset,
additional texture memory, terrain geometry, simulation rule or illumination.

`game/tests/verify_v3_terrain_shore_visual.gd` exercises the actual seeded
500km river and dry bank plus the final positive partial edge. Headless proof
was 30/30 checks, including unchanged source-sample/atlas/environment hashes,
original mesh position/color/triangle order, original texture and exact depth
metadata. Optional real Godot GL comparisons take an earlier shader directory
and output directory via `ORIGINFALL_TERRAIN_BEFORE_DIR` and
`ORIGINFALL_TERRAIN_VISUAL_OUT`; the same actual geometry, camera, noon
solar lighting and texture remain fixed before and after. These image
comparisons are not physical Android GPU/FPS certification.

Actual matched Godot Compatibility display-render result (Mesa llvmpipe,
640×320, same seeded geometry and local-noon lighting): 44/44 checks.
All four river/bank low/Balanced before-and-after pairs were rendered and
visually inspected. The bank crop's average neighboring-pixel RGB gradient
increased from .002714 to .005793 (low) and .003772 to .006081 (Balanced);
the mean channel change was .0328 and .0130 respectively. These are
descriptive raster measures, not a frame-time or artistic-quality score.
The original sample topology and river edge silhouette remain unchanged.
