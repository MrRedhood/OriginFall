# V2 additional wildlife and living asset coverage

The independent 1,500 km V2 world accepts an explicit wildlife roster revision.
Revision 0 preserves the previous V1/V2 cohort-policy digest exactly. Revision 1
adds the existing Starfish model (FAU-000116) to the existing shallow marine
habitat rule. This is not a new model or a new biological species implementation:
the original profile wild_116, its existing cohort lifecycle and simulation
rules remain the sole authority. No new creature is generated if the actual
seeded terrain fails habitat checks. The original archive is preserved.

## Save and startup contract

* `configure_virtual(seed,side_m,fauna_revision=0)`: revision 1 is supported
  only for the 1,500,000 m V2 world. Revision 0 is the unchanged default
  for direct compatibility/test callers. The game starts new V2 worlds with
  revision 1.
* The existing ecology snapshot field `v1_fauna_roster_sha256` selects the
  exact policy before ecology initialization; `revision_for_saved_digest`
  returns 0, 1, or -1 (unknown). The original revision-0 digest and historical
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
