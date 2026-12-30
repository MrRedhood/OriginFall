# V2 additional wildlife and living asset coverage

The independent 1,500 km V2 world accepts an explicit wildlife roster revision.
Revision 0 preserves the previous V1/V2 cohort-policy digest exactly. Revision 1
adds the existing Starfish model (FAU-000116) to the existing shallow marine
habitat rule. This is not a new model or a new biological species implementation:
the original profile wild_116, its existing cohort lifecycle and simulation
rules remain the sole authority. No new creature is generated if the actual
seeded terrain fails habitat checks. The original archive is preserved.

## Save and startup contract

* `configure_virtual(seed,side_m,fauna_revision=0)`: revisions 1 and 2 are supported
  only for the 1,500,000 m V2 world. Revision 0 is the unchanged default
  for direct compatibility/test callers. The initial extension started new V2 worlds with
  revision 1; revision 2 supersedes this for new games (see below).
* The existing ecology snapshot field `v1_fauna_roster_sha256` selects the
  exact policy before ecology initialization; `revision_for_saved_digest`
  returns 0, 1, 2, or -1 (unknown). The original revision-0 digest and historical
  population are not rewritten.
* Loading the wrong revision is rejected before mutating ecological state.
  There is no automatic upgrade of existing saved worlds.

## Actual geometry and selection

Both already-staged shared animal packs were inspected from their canonical Git
binary payloads: Wildlife_Avian_001.glb and Wildlife_Aquatic_002.glb. These are
the only existing active animal packs containing additional catalog models.
Of 26 extra IDs, only FAU-000116 already meets the mobile R1 <= 500 and R2 <= 150
triangle limits; the other 25 R2 tiers contain 168–182 triangles. They remain
archived until actual compact geometry can be prepared and verified. No new
asset pack is required.

Using the existing Blender 4.3.2 geometry plan, the aquatic staged derivative
was reproduced byte-for-byte (3,459,048 bytes; SHA-256
`68b537ac1db3054fe5f0f9e31d2fa4704be78edc8f6262f59aeac93d62c9f6b9`).
The existing extra model's unmodified mesh contains 340 triangles at R1 and
120 at R2. All three tiers have zero degenerate triangles, bad skin vertices,
or invalid UV accessors. R1 is unskinned, so V2 uses the existing static MultiMesh policy
rather than loading its high-detail R0 rig. Actual imported mesh counts are
checked before batching. Existing packs, animation records and the prior
geometry generation plan remain unchanged. There is no additional pack I/O.

## Coverage and verification

* Revision 0: 20 seed/managed selection IDs, 34 admitted lifecycle model IDs.
* Revision 1: 21 selection IDs, 35 admitted lifecycle model IDs (25 original
  primary IDs plus 10 dedicated juvenile variants).
* Catalog: 156 original animal visual IDs with 144 existing lifecycle species
  keys and animation records; 32 dedicated juvenile IDs (not species).
  131 original and 22 juvenile visual IDs remain outside the mobile roster.
  This does not mean all domestic animal models have a working in-game herd
  acquisition flow; the actual managed-admission API still requires a
  validated receipt from a real husbandry authority.
* Citizen catalog: all 138 original exact appearance IDs remain registered.
  The mobile 26 human compact variants cover every supported human age/sex
  group; all R0 <=2200, R1 <=650, R2 <=150. The other 112 original records
  remain archived for mobile because they lack verified full compact
  derivatives or require unsupported species population authorities.
  Rendering never creates a person, name, sex, age, or species identity.

Actual Godot 4.8 host checks in this change:

* 411/411 deterministic revision, real habitat, real cohort, save/restore and
  cross-revision refusal tests (`verify_v2_fauna_extension.gd`).
  Nine of 400 actual seeded locations offered the additional species; normal
  patch activation created it. Real imported-pack mode: 416/416.
* 7/7 isolated actual imported-pack MultiMesh checks
  (`verify_v2_shared_fauna_render.gd`, now in the existing geometry verifier).
* 17,588/17,588 catalog/profile/identity resolution assertions
  (`verify_living_catalog_identity.gd`), including actual 30-person roster.
* Existing virtual fauna regressions: 344/344; existing animal ecology
  scenario: zero failures.

The above are host tests, not physical Android measurements. The strict mobile
LOD and active cache/entity limits remain in force.

## Revision 2: additional compact shared-pack wildlife

A subsequent V2 roster revision preserves both older digest values verbatim:
`2f1798ab823922759049cf3d5959177ed8f3e3290a937b88bf66d61fa3d1941a`
(revision 0) and
`6e2c634f37045fbca6cfd4cf0143932852a042df6cfc35856637d49ea461b046`
(revision 1). Revision 2 uses
`7ec2028a00884187e50150c8a8b660debdee514f5f391550cfb4bef75febd602`.
Fresh V2 games select revision 2; saved worlds select their exact persisted
policy before ecology initialization, with no hidden upgrade. Revision 2
admits 29 selection IDs and 43 total lifecycle model IDs (33 primary + 10
dedicated juvenile). The other 123 primary and 22 juvenile IDs remain outside
the admitted mobile roster.

Eight existing models were optimized with the existing Blender 4.3.2 pipeline:

| ID | Existing model | R1 | R2 | Habitat sites / actual normal spawned |
|---|---|---:|---:|---:|
| FAU-000058 | Eagle | 456 | 148 | 241 / 2 |
| FAU-000059 | Falcon | 456 | 148 | 241 / 1 |
| FAU-000060 | Owl | 454 | 148 | 209 / 2 |
| FAU-000066 | Woodpecker | 456 | 148 | 209 / 7 |
| FAU-000067 | Swan | 454 | 148 | 76 / 4 |
| FAU-000096 | Catfish | 456 | 148 | 69 / 2 |
| FAU-000104 | Octopus | 456 | 148 | 67 / 5 |
| FAU-000114 | Shrimp | 456 | 148 | 60 / 15 |

All eight keep existing species identity, habitat, diet and lifecycle authority.
No extra juvenile dependency, new texture or pack is introduced. All compact
roles are static R1/R2 MultiMesh presentations (the original R1 lacks skin;
the V2 tier never loads the R0 rig for these models). All original animal
animation and source assets are preserved. All eight R2 roles have zero
degenerate, invalid skin or bad UV records. Actual decoded vertex attributes
and indices are unchanged for all 15 pre-existing R0/R1/R2 roles of the five
earlier shared-pack species. Existing pack and mesh cache limits remain
unchanged (68 cached model roles, bounded visible population).

Geometry pack bytes (same two canonical packs and existing four atlas maps):
6,148,244 → 6,217,784 (+69,540 bytes). Actual derivative SHA-256 values:

* Aquatic: `b627e1da847e36bde5af47d86d3790720d0c2d9cf65acf96c248e45da694079c`.
* Avian: `9925f02f63b07207a02fbcf86d986d6188a713765861051941afcfc83f2fd8e0`.

Both packs have two 1024×1024 atlas images. The standard texture derivative
converts only the demonstrated opaque avian albedo PNG to JPEG (avian pack
2,668,112 bytes after conversion); preserves the normal map and aquatic
alpha-containing shared atlas (3,477,512 bytes). No texture exceeds the
existing 1024 atlas cap. Existing Android ETC2/mipmap staging policy remains
in force. This is a verified host payload, not a physical-device memory test.

Actual Godot 4.8 checks:

* `verify_v2_fauna_revision2.gd`: 711/711 (old exact digests, actual seeded
  habitats/normal spawn, all eight actual cohort round trips, atomic old/new
  cross-revision rejection).
* `verify_v2_shared_fauna_render.gd`: 118/118 on both actual final texture
  derivatives, R1/R2/R1 transition checks for all nine extension IDs.
* Revision-1 render regression: 416/416; revision-0 virtual fauna: 344/344.
* Expanded scratch geometry proof included all thirteen shared-pack variants
  (131/131 real imported render checks), and the current verifier checks
  every new model alongside original base roles.

The earlier revision-1 audit counts above are historical revision-specific
measurements, not claimed current totals.
