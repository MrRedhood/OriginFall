# Android V1 geometry derivatives (29 December 2026)

This is a build-time derivative pipeline, not a second source library. The
approved source plan is `game/data/v1_geometry_plan.json`. The output
allowlist with exact immutable source and derivative SHA-256, byte size,
and model roles is `game/data/v1_geometry_overlay.json`. The plan covers
the exact current V1 roster: 20 animal primaries, 4 lifecycle primary
dependencies, 10 separate juvenile age presentations, 20 vehicles, and
151 authored building visuals. Two additional procedural routes do not
own GLB meshes. No new primary model IDs are introduced.

## Reproduce and verify

From the repository root, with the full canonical asset tree or its
reversible `assets_archive/<original relative path>` mirror:

```sh
python world_generation/tools/generate_v1_geometry.py \
  --repo-root . --output /tmp/originfall-v1-geometry --blender /path/to/blender
python world_generation/tools/generate_v1_geometry.py \
  --repo-root . --output /tmp/originfall-v1-geometry --verify-only
python world_generation/tools/verify_v1_geometry.py \
  --repo-root . --geometry-root /tmp/originfall-v1-geometry \
  --godot /path/to/godot --report /tmp/originfall-v1-geometry-qa.json
```

The official Blender 4.3.2 Linux x64 release (build hash
`32f5fdce0a0a`, archive SHA-256
`4da1c956673c0485e63054e563ee69198cc8f80d8157dd7592dffc8a6a5592e6`)
reproduced all 77 derivative hashes exactly. A distro Blender 4.3.2
independent generation matched too. The command rejects changes to
any canonical source hash, different tool version, missing output, extra
output, wrong role coverage or derivative SHA/size. It never overwrites
canonical assets; the generated output directory has the overlay's
`assets/runtime/v1/...` files. V1 export stages them at their approved
normal Godot target. The normal legacy staging profile retains the old
source packs and registry. Derived binary blobs need not be committed.
Geometry is applied before texture optimization; the final texture
derivative needs its own integrity/size checks.

## Far tiers

The Blender decimator works from the existing R1 geometry in glTF-local
coordinates. It preserves UVs, vertex color where present, valid skin
weights (maximum four influences normalized), source skin/joint identity
where that tier is skinned, original materials/images and animation
records. Only a new far-role mesh/node or the existing oversized R2
mesh binding is changed. The original binary buffer prefix, near/mid
roles and their skin/animation data remain intact. Existing unskinned
far R1 aquatic/avian models remain unskinned at R2; their R0 animation
rig is preserved. The R2 is for distant, deliberately static
presentation, not a close-up replacement.

| Selected geometry | R1 triangles (sum) | Final R2 (sum) | Final max | Missing R2 added | Existing oversized R2 reduced |
|---|---:|---:|---:|---:|---:|
| 34 fauna presentations | 13,118 | 5,036 | 149 | 24 | 10 |
| 20 vehicles | 4,133 | 3,412 | 199 | 20 | 0 |

Fauna R2 counts: 148–149, average 148.12. Vehicle R2 counts: 77–199,
average 170.60. Zero degenerate triangles, invalid skin weights or UV
accessors in the selected generated far tiers. No skin donor repair was
needed. The broad silhouette guard retained fauna dimensional extent
ratios 0.844–1.038 and vehicle ratios 1.000–1.043 relative to source R1.
These are geometry checks, not a guarantee of indistinguishable close-up
appearance. All original animal paths and behavior bindings are retained.

## Building footprint normalization

151 authored V1 buildings were audited using their real GLB
local-space R0 bounds. Before: 73 exceeded 1 mm in ground Y, 107
exceeded 1 mm in visible X/Z AABB center. The presenter extracts mesh
resources, so shifting node matrices alone would not correct its
placement. Derivatives instead translate the actual position accessors;
where data is shared a private accessor/mesh is allocated. UVs,
indices, materials, role topology and all 1,749 nonselected sibling
mesh nodes were independently preserved.

All 148 ordinary R0 meshes now have ground Y=0.0, all 151 footprint
centers are within 1 micrometre of X/Z=0, 725 selected visual roles were
checked (602 translated). Each ordinary role's ground Y is corrected
to avoid LOD floating; every role shares a single R0 X/Z correction so
horizontal LOD alignment is preserved. There were zero degenerate
triangles in all selected roles. Exactly three intentional below-grade
exceptions retain the original Y datum:

- `BLD-000010`: authored wetland pile supports at −0.20 m, in
  `assets/authoring/primitive_shelters_001.py`.
- `BLD-000017`: authored stilt supports at −0.18 m, in
  `assets/authoring/early_housing_002.py`.
- `BLD-000032`: authored lined rain catchment basin at −0.36 m, in
  `assets/authoring/settlement_infrastructure_004.py`.

These are tagged as foundation exceptions in the V1 core manifest. The
normalizer refuses unknown deeper or raised datums rather than guessing.
It does not implement terrain excavation or change a building's gameplay
footprint rule.

Selected building source pack bytes: **100,419,252**; derivative-or-
unchanged source pack bytes: **100,415,224**. Selected fauna and vehicle
source pack bytes: **61,329,492**; geometry derivative bytes:
**62,048,732**. Combined selected geometry becomes **162,463,956 bytes**
before texture optimization, versus **161,748,744 bytes** before geometry.
LOD addition can slightly increase disk bytes while reducing rendered
triangle work. Geometry derivatives present in the 77-pack overlay total
**153,550,764 bytes** (4 unchanged building packs remain exact originals).
A shared runtime pack may still contain archived sibling nodes; this
pipeline specifically does not delete or remap them.

## Real host validation and limitations

Exact regeneration: 77 packs, 153,550,764 bytes, all SHA-256 matches,
81 canonical input packs. Independent source checks: **3,940**. Godot
4.8 actual host headless import/mesh/pose QA: **7,479 assertions** across
54 far-tier models and all 725 selected building role meshes,
**1,740 sampled poses, 426,072 weighted vertex samples, 435 clip
checks**, zero failures. Initial actual V1 animal presenter tier test:
241/241 on all 34 selected fauna presentations.

These are Blender and Godot host results. They are not Android-native
GPU performance, measured VRAM savings or a guarantee of 35–60 FPS on
a physical 3 GB Android phone. Vehicles have validated reusable render
tiers; independent vehicle traffic/logistics simulation was not created
by this geometry task.

## V1 static fauna batching

The V1 stage marker `application/config/v1_content_tier="v1"` enables
strict far-role resolution in the existing `animal_animation_presenter.gd`.
Its R0 near rig and existing clip behavior are unchanged. R1 mid and
R2 far are static MultiMesh instances, baked once from the original
rest skin; the near actor remains animated and owns its exact existing
render identity. A failed rest-bake guard falls back to the original
static rig rather than distorting an animal. Verified V1 packs do not
need that fallback. The headless test checked every selected model in
both R1 and R2; maximum rest-position change **0.000089969 m** (<0.1 mm).

`v1_fauna_batch.gd` groups by exact source + role + material and 128 m
sector. It keeps dense, swap-removed transforms with explicit visible
slot counts, no per-actor MeshInstance or skeleton in static tiers.
Sector AABBs expand immediately and shrink at most once per process
frame. A lightweight actor wrapper preserves stable identity and
picking across sector movement. Bounded limits: 512 instances,
512 sectors, 68 rest mesh cache records, and immediate last-reference
release of cached materials. R2 disables expensive far shadows. Legacy
mode never constructs this manager and retains its previous render path.

Actual headless Godot verification: **1,504/1,504** assertions, all 34
selected animal presentations. A 64-wolf same-sector synthetic visual
fixture used **one MultiMeshInstance3D (64 visible slots)**, then split
into two sectors, removed alternating entities, and reconciled exact
logical picking transforms and no leaked render actors. Near R0
authored/native walking remained valid. This is a structural batch
count, not measured GPU draw calls: Godot's dummy backend cannot read
an uploaded GPU matrix. Hardware GLES verification still needs a
graphics-capable run; attempted local Xorg dummy display was unavailable.

`LivingWorld.set_virtual_view_zoom` connects only the new virtual
world plus the V1 content marker. Default normal zoom uses R1, close
zoom (enter at <=110 and <=65 m actor distance) R0, distant/high zoom
R2. Distinct exit thresholds reduce LOD pop; tier-aware visual receipts
cannot wrongly reuse a mid model as far. Legacy 230 m near/far behavior
is unchanged. Pure tier policy **48/48** tests; actual VirtualWorld
seed42981 ecology **31/31** tests successfully focused the genuine
published brown bear, switched zoom35/260/900/35 to R0/R1/R2/R0,
kept exact stable wrapper identities on unchanged inputs, and preserved
the authoritative ecology hash throughout.

For the actual staged world (including planar virtual authority and
V1 animals) run:

```sh
godot --headless --path /path/to/staged-v1 \
  --script res://tools/verify_v1_living_fauna_lods.gd
```

No vehicles are invented to make a traffic demo, and no player-facing
simulation authority changes are introduced by the batch presenter.
