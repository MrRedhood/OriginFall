# Native terrain material refinement (presentation only)

Existing native 100 m cells and exact 3.2 km class chunks remain unchanged.
This is an optical refinement of the known plains, forest, hills, mountains,
river, lake, wetland, desert and coastal-land classes, not a native elevation
model, river geometry, exact shoreline, deposit, species, weather measurement
or passability map. Sharp chunk-class boundaries remain honest because the
native data do not identify a surveyed subcell boundary. Cover and all native
simulation inputs remain unchanged.

The same original, shared 256×256 mipmapped terrain-detail texture is reused
at stable 240 m and 24 m scales. Performance/Balanced require exactly these
two samples; Detail adds one optional 8 m optical grain sample. Performance
skips normal derivatives entirely; Balanced/Detail have restrained
distance-faded optical normals, never displaced vertices. Sand uses only
slight directional grain; river/lake classes have smoother blue/slate roughness
and close optical grain, without an invented current direction or reflective
render pass. Coast remains land. Class-specific secondary hues evoke
soil/litter/stone/peat/sand; the literal base colors remain exactly the
existing regional map class palette.

Native material custom uniforms are reduced from six declarations to two:
one packed vec4 containing the exact bounded phase, observed native class and
effective visual-quality level, plus the existing sampler. Class palette and
roughness constants do not add shader uniform vectors. All texture periods
and directional scales are continuous at the exact chunk boundaries, with
720 m bounded integer phase; rebasing never changes phase. No additional
geometry, draw calls, texture files, pack loading, world queries or material
allocations on quality changes. The existing native stream limits and
decorative cover budgets remain unchanged.

## Actual validation

Godot 4.8, OpenGL ES 3.2 Compatibility, Mesa llvmpipe Linux: actual rendered
before/after nine-class galleries at strategy (220 m), close (8 m) and wide
(1800 m), and actual seed20261227 arrival/desert camera captures. Both actual
arrival renders had four chunks and exactly 475 decorative instances, with
identical native state hash:
`e91551af9b91cf6774b74a5c6f7abae71ef3f85b2245a77cef6cb1a649f38455`.
Visual review softened an initial over-cloudy contrast and excessive sand
streaking; final material is still conservative class-level texture art,
not photo-realistic surveyed topography.

Measured initial/final rendered pixel samples at 220 m: mean within-class
luminance standard deviation 5.37 → 9.30 (8-bit pixel scale); mean
neighboring luminance difference 0.980 → 2.015. Mean RGB distance between
river/lake 45.0 → 56.7 and wetland/coast 82.8 → 113.1. These measures
demonstrate visible variation and class separation, not an FPS or realism
score. Actual rendered comparison sheet and machine-readable pixel metrics
are included in local QA evidence. The optional graphical fixture
`character_qa/render_native_surface.gd` takes
`ORIGINFALL_NATIVE_SURFACE_RENDER` output directory and requires a real
GLES-rendering Godot display (headless dummy cannot provide pixels).

- `verify_native_surface_material.gd`: 391/391 actual native/material checks,
  packed custom shader uniforms, exact phase and class/cost, shared mipmapped
  texture, unchanged mesh extents, no extra native queries/rebuilds on quality
  changes, phase continuity through both world extremes, exact rebasing
  and native state hash.
- Native chunk stream: 295/295 checks, 128/128 native derived cache cap.
- Native decorative cover: 23,265/23,265 checks, max 769 instances /
  159,912 triangles, existing budget preserved.
- Native regional map: 1,109/1,109 checks, cache 320.
- Auto actor hook: 15/15 checks, actual retained actor.
- Native physical navigation: 17/17 checks. Native citizen-reconciliation
  regression: 149/149 with exact required fixture GLBs imported.
- Actual Godot GLES captures: zero runtime graphics errors; no physical
  Android GPU/FPS validation. Reducing custom uniform count does **not**
  establish a fix for Android emulator-specific GLSL linking failures; the
  engine/driver diagnosis is separate.

The native scene integration consists only of two render-only quality profile
hooks: apply effective quality to existing materials and initialize effective
quality before a new stream bind. Mapped-geography providers can keep their
existing geometry/authoritative class bindings without changing this shader.
