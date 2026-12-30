# V2 additional wildlife and living asset coverage

The independent 1,500 km V2 world accepts an explicit wildlife roster revision.
Revision 0 preserves the previous V1/V2 cohort-policy digest exactly. Revision 1
adds the existing Starfish model (FAU-000116) to the existing shallow marine
habitat rule. This is not a new model or a new biological species implementation:
the original profile wild_116, its existing cohort lifecycle and simulation
rules remain the sole authority. No new creature is generated if the actual
seeded terrain fails habitat checks. The original archive is preserved.

## Save and startup contract

* `configure_virtual(seed,side_m,fauna_revision=0)`: revisions 1–6 are supported
  only for the 1,500,000 m V2 world. Revision 0 is the unchanged default
  for direct compatibility/test callers. The initial extension started new V2 worlds with
  revision 1; revision 2 supersedes this for new games (see below).
* The existing ecology snapshot field `v1_fauna_roster_sha256` selects the
  exact policy before ecology initialization; `revision_for_saved_digest`
  returns 0–6, or -1 (unknown). The original revision-0 digest and historical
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
The previous fresh V2 policy selected revision 2; saved worlds select their exact persisted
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

## Revision 3: complete already-staged avian/aquatic shared packs

The next independent V2 cohort revision admits every remaining approved
nonfictional species in the same two already-staged animal packs. Exactly
17 additional existing IDs become eligible when their current authoritative
habitat rules permit. No new source pack, texture, species biology, or
simulated inhabitant is fabricated. Revision 3's exact policy SHA-256 is
`a99529d8b6326c73d5fb0dddc79649a7a06a079080bb55ec93e83088ea818179`.
All three older digests above remain byte-for-byte the same. Startup chooses
the saved policy before ecology initialization; fresh V2 games may select
revision 3. No automatic save upgrade or legacy planet change.

| ID | Existing model | R1 tris | R2 tris | Habitat sites / actual normal spawned |
|---|---|---:|---:|---:|
| FAU-000057 | Vulture | 456 | 148 | 1258 / 1 |
| FAU-000063 | Parrot | 456 | 148 | 174 / 5 |
| FAU-000064 | Toucan | 455 | 149 | 174 / 2 |
| FAU-000065 | Hummingbird | 456 | 148 | 174 / 7 |
| FAU-000070 | Flamingo | 454 | 148 | 243 / 1 |
| FAU-000071 | Pelican | 454 | 148 | 243 / 1 |
| FAU-000072 | Seagull | 454 | 148 | 578 / 12 |
| FAU-000074 | Penguin | 456 | 148 | 23 / 3 |
| FAU-000098 | Electric eel | 456 | 148 | 220 / 2 |
| FAU-000099 | Seahorse | 456 | 148 | 128 / 3 |
| FAU-000100 | Clownfish | 456 | 148 | 128 / 5 |
| FAU-000105 | Squid | 456 | 148 | 338 / 1 |
| FAU-000107 | Jellyfish | 456 | 148 | 338 / 5 |
| FAU-000108 | Sea turtle | 456 | 148 | 128 / 2 |
| FAU-000112 | Crab | 456 | 148 | 311 / 2 |
| FAU-000113 | Lobster | 453 | 149 | 311 / 3 |
| FAU-000123 | Axolotl | 456 | 148 | 220 / 2 |

Original habitat and lifecycle approximations are preserved; these are
representative game populations, not scientifically validated biology.
Existing asset/lifecycle profiles are not changed. No added juvenile pack is
required (one already-existing model per added lifecycle key). All new R2
roles have zero degenerate triangles, incorrect skin vertices or bad UV
accessors. Existing R1 meshes are unskinned; the mobile renderer uses static
R1/R2 batches, not R0 rigs. All 39 decoded previous-role attribute/index data
were verified unchanged. Cache and visible entity limits remain unchanged.

Blender 4.3.2 derivative geometry packs: 6,217,784 → 6,351,164 bytes (+133,380),
same two packs and four existing atlas textures. Actual new derivative hashes:

* Aquatic: `8d6df6d0fafb061fe465e681b8b90f5cabac0b16c5c7a0302f2e6eaa20e274cd`.
* Avian: `2134ae41f9f078a4f3b5761b9a37fde28eb49b89ec603761015e2b86fc25d96b`.

The standard texture pipeline preserves aquatic alpha-containing maps and
normal maps and converts only the previously proven opaque avian albedo.
Final staged texture-derivative bytes are 3,532,500 aquatic and 2,746,504
avian, with the same four 1024×1024 atlas textures. ETC2/mipmap policy is
unchanged. Incremental geometry bytes after texture staging are also 133,380
bytes. Physical Android RAM, thermal behavior and FPS are unverified.

* `verify_v2_fauna_revision3.gd` 3,476/3,476: three actual seeded virtual
  worlds (42981, 20261230, 712553), normal patch activation for all 17 exact
  added models, actual cohort save/load and old/new atomic rejection.
* `verify_v2_shared_fauna_render.gd` 339/339 on both actual final
  texture-derivative packs, all 26 revision 1–3 extension IDs, exact
  R1/R2/R1 transition counts and bounded static instances.
* Revision 2: 711/711, revision 1: 411/411 (authority), revision 0: 344/344.

Revision 3: 46 admitted selection IDs, 60 lifecycle model IDs (50 primary +
10 dedicated juvenile). 106 primary and 22 juvenile visuals remain outside
the mobile roster; the two shared packs are now completely connected.
Every one of the 26 human citizen visual archetypes is already in the mobile
registry (all 6 age stages and both sexes, 12 groups). The remaining 112
original citizen archetypes are nonhuman species and separate source packs.
They cannot be falsely substituted as humans; actual approved independent
species population authority and verified compact derivatives are still
required.

## Revision 4: one compact terrestrial shared pack

Revision 4 extends the existing wildlife authority with 16 authored
nonfictional models in the single existing terrestrial wildlife pack
`Wildlife_Terrestrial_037_001.glb`. All currently approved individual
habitat/lifecycle rules remain unchanged. The exact revision-4 digest is
`dbc26da5a795e3ef46d4559c9770a9ed0029fed5003b1199bc83405478b9a29c`.
All previous digests stay byte-for-byte unchanged; existing save payloads
select revisions 0–3 before ecology initializes. Fresh V2 games can select
revision 4. No conversion or silent new population in an old saved world.

| Existing ID | Model | R1 tris | R2 tris | Habitat sites / actual normal spawned |
|---|---|---:|---:|---:|
| FAU-000037 | Komodo dragon | 456 | 148 | 370 / 3 |
| FAU-000038 | Python | 456 | 148 | 370 / 1 |
| FAU-000039 | Cobra | 456 | 148 | 370 / 2 |
| FAU-000041 | Tortoise | 456 | 148 | 618 / 7 |
| FAU-000042 | Frog | 453 | 148 | 207 / 1 |
| FAU-000043 | Salamander | 456 | 148 | 207 / 1 |
| FAU-000044 | Hedgehog | 432 | 148 | 1397 / 2 |
| FAU-000045 | Porcupine | 436 | 148 | 618 / 6 |
| FAU-000046 | Mole | 456 | 148 | 1397 / 1 |
| FAU-000047 | Squirrel | 456 | 148 | 1397 / 2 |
| FAU-000048 | Rat | 456 | 148 | 1397 / 2 |
| FAU-000050 | Bat | 456 | 148 | 1397 / 1 |
| FAU-000052 | Ant | 456 | 148 | 1397 / 3 |
| FAU-000053 | Termite | 456 | 148 | 236 / 3 |
| FAU-000055 | Dragonfly | 456 | 148 | 31 / 1 |
| FAU-000056 | Earthworm | 340 | 144 | 1397 / 1 |

Original canonical GLB: 3,890,764 bytes, SHA-256
`282b2466534685beab9e98e811166c3c3205a817078bb535f9a434dda36013b5`.
The existing Blender 4.3.2 pipeline prepares 15 compact 148-triangle R2
meshes; the original 144-triangle earthworm R2 already passes. All 16 R2
meshes have zero degenerate, bad skin and bad UV records. R0 and R1 remain
original; R1 is unskinned and rendered as static MultiMesh in compact V2.
Final texture-derivative GLB 3,989,748 bytes, SHA-256
`d545cac89b2fef21a9c1600e01added161246b80f06a5110617405f20f5e19ee`.
Both unchanged 1024×1024 PNG atlases (normal and alpha-capable albedo) pass
the existing atlas-cap policy. No texture is silently replaced. Mobile
runtime still applies the existing ETC2/mipmap policy.

The separate exact revision-4 descriptor adds only this pack to the V1
stage; the base manifest, archive inventory and old cohort digests remain
historical and unchanged. Current V1 selected canonical pack bytes:
246,879,352 → 250,770,116, 143 →144 packs (existing caps 300 MiB/240 packs).
The actual staged geometry/texture payload increment is 3,989,748 bytes.
The legacy/integrated staging already included the exact canonical original
pack; it remains exactly one source in the 205-pack selection, and the
existing integrated 421 MiB cap receives zero additional GLB bytes.
No cache limit or pack preload was increased. Physical Android performance
has not been measured.

Actual Godot 4.8 verification: **3,510/3,510** across the same three seeded
virtual worlds, normal patch activation of all 16 exact species, cohort
snapshot round trips, revision0–4 digest equality and cross-revision
atomic rejection. The actual final imported-pack renderer verified
**547/547** R1/R2/R1 checks on all 42 extension identities. The explicit
stage descriptor tests also prove exact pack eligibility, cap retention,
legacy source preexistence, and failure for a tampered or missing descriptor.

Revision 4: 62 selection IDs, 76 total lifecycle model IDs (66 original
primary +10 dedicated juvenile). 90 original primary and 22 dedicated
juvenile visuals remain outside the mobile roster.

## Revision 5: verified original compact fish-school and honeybee cohorts

Revision 5 introduces just two existing nonfictional cohort models from one
already-authored shared pack, `Priority_Ecology_Final.glb`. Existing
freshwater and warm vegetated-land habitat rules, cohort identity and biology
remain the only authorities. The exact revision-5 digest is
`3b666cafd716a89fc0de70d5b4e566bb9e2c8bb0e8ea04bf98afc4f3aff1f3d7`.
Previous save-policy digests 0–4 are unaffected. Revision 5 can be selected
only for a V2 world, and old snapshots are never silently upgraded.

| ID | Existing model | R1 tris | R2 tris | Habitat sites / actual normal spawned |
|---|---|---:|---:|---:|
| PAN-000059 | Wild river fish school | 456 | 150 | 248 / 4 |
| PAN-000060 | Honeybee colony and hive | 172 | 100 | 1932 / 4 |

The existing river-fish freshwater-depth and bee warm-vegetated-land rules
admit the two models only where actual seeded habitat permits. Their
represented population remains one bounded ecological cohort record (the
existing 1–12 represented count) and does not create human citizens or
multiple actor identities. The existing model approximations are retained;
this does not add new detailed pollination, honey production or biological
claims.

Both authored R2 roles already meet the cap. Blender 4.3.2 geometry verifier
reports `existing_verified` for both (zero degenerate triangles, invalid
skin vertices or bad UV accessors). R1 and R2 have no skin; the V2 renderer
uses actual static MultiMeshes. The exact original GLB is the actual mobile
staged payload, 2,627,120 bytes, SHA-256
`9839c3396e341366f23edf19e2c50b4e072cbc94a7929327210f77008207771d`.
Both original 1024×1024 PNG atlases satisfy the atlas cap; the texture
pipeline independently preserves the exact GLB hash/bytes. No derivative
geometry file or fake overlay is emitted. The dedicated rev5 descriptor
permits only this exact verified original source, IDs and hash.

Current V1 stage canonical raw GLB payload: 253,397,236 bytes,
145 packs (prior 250,770,116 B /144 packs). Existing 300 MiB/240
core cap and 360 MiB source cap remain unchanged. The integrated legacy
selection already contains the exact same original pack (one of 205 packs);
zero additional GLB bytes against its 421 MiB bound. This adds just one lazy
compact pack and does not raise any runtime cache or active entity limit.

Actual tests:

- `verify_v2_fauna_revision5.gd`: **3,461/3,461** across the same three
  real virtual world seeds, exact old/new digest selection, actual normal
  fish and bee cohort admission, seven completed game days with actual
  plant stock and 256-unit work limits, preserved represented counts and
  deterministic snapshot round trips, atomic cross-revision rejection.
- `verify_v2_shared_fauna_render.gd`: **573/573** exact imported
  original/derivative pack checks for all 44 extension roles, including
  real fish/bee R1/R2/R1 changes and one bounded instance per cohort.
- `test_v5_fauna_stage.py`: **2/2** exact source staging and fail-closed
  tampered/missing original descriptor; previous stage test 2/2 and
  existing texture pipeline 7/7.

Revision 5: 64 selection IDs and 78 lifecycle model IDs (68 primary +
10 dedicated juvenile). The other 88 primary and 22 dedicated juvenile
visuals remain outside the current mobile roster. Physical Android
performance and production-level scientific ecology remain unverified.

## Revision 6: two additional exact authored aquatic packs

Revision 6 adds 14 existing aquatic wildlife model IDs through two additional
compact authored packs. The existing procedural water categories, depth and
temperature envelopes, lifecycle keys and survival behaviors remain the
sole authority. Both packs contain only the specified existing IDs and require
no separately staged juvenile dependency. No marine habitat, population or
scientific behavior is fabricated. Exact revision-6 digest:
`603a5c4f4eafb8534a251dccc2692f7f7471747a63796403e11e99c5425a5c53`.
Revision 0–5 digests remain byte-for-byte unchanged. Old worlds select their
saved exact revision; fresh V2 worlds can select 6.

| ID | Existing model | R1 tris | R2 tris | Real suitable sites / normal spawned |
|---|---|---:|---:|---:|
| FAU-000081 | Dolphin | 456 | 148 | 338 / 1 |
| FAU-000082 | Orca | 456 | 149 | 295 / 1 |
| FAU-000083 | Blue whale | 456 | 148 | 295 / 3 |
| FAU-000084 | Humpback whale | 456 | 148 | 295 / 2 |
| FAU-000085 | Sperm whale | 456 | 148 | 295 / 1 |
| FAU-000086 | Great white shark | 456 | 148 | 295 / 2 |
| FAU-000088 | Hammerhead shark | 456 | 148 | 309 / 1 |
| FAU-000089 | Whale shark | 456 | 148 | 309 / 3 |
| FAU-000090 | Manta ray | 456 | 148 | 309 / 3 |
| FAU-000091 | Stingray | 456 | 148 | 311 / 1 |
| FAU-000109 | Seal | 456 | 148 | 27 / 1 |
| FAU-000111 | Walrus | 456 | 148 | 27 / 1 |
| FAU-000124 | Manatee | 456 | 148 | 128 / 2 |
| FAU-000125 | Platypus | 456 | 148 | 207 / 1 |

Exact canonical sources:
- `Wildlife_Aquatic_037_001.glb`, 2,126,664 B, SHA-256
  `8cfe0f061002b531e7eb49a31f1a0131cf0f3a404aa019cdd6311a4fff37ea24`.
- `Wildlife_Aquatic_003.glb`, 913,836 B, SHA-256
  `b139e45ed9a0be826dc0d7b4c6328cc4398e4d94656fa0a0472ea6368b9f5b2d`.

Blender 4.3.2 compact geometry derivatives:
- Large aquatic geometry: 2,183,216 B,
  `f6b197df431ffe64d452b31d97b717406b75c3cb305bea7d2acada244773dc0c`.
- Small aquatic geometry: 937,064 B,
  `bc8d0fa3b476b241fa0f9a973419477c051de58753bfbc7ed4532af157a6a5b6`.

All new R2 meshes have zero degenerate triangles, bad skin vertices and
invalid UV records. Existing original unskinned R1 and skinned R0 geometry
are unmodified; V2 compact rendering uses the static R1/R2 roles.
Actual standard texture derivative (four 1024×1024 atlas images across the
two packs; only proven opaque albedo PNGs converted to JPEG):
- Large pack 1,495,696 B,
  `b534311e55db4441d7ae66926ca0cf4353d930f6beeaa8d59358615b0b552ab3`.
- Small pack 665,856 B,
  `7b3f2403b899cd3c14ca14a8725476cbbd95ec048a6a4264a118b7eae93da801`.

Current selected V1 stage canonical raw bytes 256,437,736 B (previous
253,397,236 B; +3,040,500). 147 packs (previous 145), existing 300 MiB/240
core and 360 MiB source cap unchanged. Actual combined additional final
texture-derivative GLB payload is 2,161,552 bytes. The integrated legacy
selection already includes both original packs (205-pack selection); this
adds zero bytes to its 421 MiB cap. New packs are on-demand, with unchanged
mesh/pack/visible actor limits.

Actual Godot 4.8 verification:
- `verify_v2_fauna_revision6.gd` **3,588/3,588** across three actual seeded
  virtual worlds (42981, 20261230, 712553). All 14 genuine natural cohorts
  appear through normal patch activation, actual one-day survival work
  respects the 256-unit work budget, progressed ecosystem round trips
  preserve their persistent identities and all old/new save revisions are
  rejected atomically when mismatched.
- `verify_v2_shared_fauna_render.gd` **756/756** actual imported compact
  geometry and texture-derivative tests for all 58 extension model IDs, with
  R1/R2/R1 transition checks and static cached model roles bounded ≤68.
- Stage cap and selected exact source/hash checks passed, including
  `test_v6_fauna_stage.py` **2/2**, previous revision-5 stage **3/3**,
  revision-4 stage **2/2**, and existing texture pipeline **7/7**. The
  existing exact current card-index validation also passes after the
  building roster/card refresh.

Revision 6: **78 selection IDs / 92 lifecycle model IDs** (82 primary,
10 juvenile). Another 74 primary and 22 dedicated juvenile visuals remain
outside the mobile roster. Original ecological approximations are not
scientifically validated; physical Android performance remains unverified.

## Revision 7: four genuine skinned terrestrial wildlife models

Only the exact existing archived African leopard (FAU-000005), gorilla
(FAU-000011), chimpanzee (FAU-000012) and baboon (FAU-000013) are added.
All four already have ordinary terrain-suitability and lifecycle records;
no dedicated juvenile dependency exists for these four, so the existing
age-scaled visual fallback remains authoritative. This is opt-in new-world
roster revision 7; previous roster digests remain unchanged. New digest:
`e2e23479ed7424e478c1424bc22510945d5db837efd64de3dcd3a24a1e7d7ff2`.

Blender 4.3.2 generated exact-source R2 derivatives. Existing skinned R1
meshes retain their original geometry, UVs, bones, weights and clips;
close-detail city rendering plays the original R1 native animation
and mid/far roles use the existing verified skin-to-static batching.
R1/R2 triangles respectively: leopard 347/149, gorilla 305/149,
chimpanzee 313/149, baboon 302/148. Actual geometry inspection confirmed
zero degenerate triangles, invalid weights and invalid UV accessors for
all eight roles; original R0/R1 binary records and animations unchanged.

Source inputs: four packs totaling 6,896,196 B; geometry derivatives
6,966,796 B; actual standard texture derivatives 4,373,268 B, with
proven texture caps and opaque-image conversion. Original sources
are unchanged. Existing core canonical total 263,333,932 B / 151 packs,
below unchanged 300 MiB/240 pack limits. The 205-pack integrated legacy
stage already includes these four original models exactly once; no added
legacy source bytes. Loading remains on demand, with existing limits
of eight cached packs, two pending loads and 68 cached static roles.

Actual Godot 4.8 verification: `verify_v2_fauna_revision7.gd` **3,502/3,502**
checks across three seeds; genuine normal spawns 1 leopard, 4 gorillas,
3 chimpanzees and 3 baboons. Actual one-day survival progress, bounded
256-unit daily work, save/restore continuation, exact older digests
and atomic roster mismatch rejects passed.
`verify_v2_shared_fauna_render.gd` **991/991** checks using the actual
final texture-derived GLBs, including native walk playback, exact
R1/R2 skin-baked tier transitions, four simultaneous near rigs, role
and pack cache bounds, and no ghost actor. Geometry verification
script and fail-closed stage descriptor checks cover the four exact
source SHA-256/size/model correspondences.

Revision 7: **82 spawn IDs / 96 model IDs** (86 primary, 10 juvenile).
Another 70 primary and 22 dedicated juvenile visuals remain outside
the mobile roster. Seven other real candidates had actual seeded
habitat witnesses but could not be admitted because their source
blobs were unavailable in the local checkout and attempted remote
retrieval failed. All 24 remaining fictional wild species lack a
matching current V2 generated habitat witness; no invented habitats
or fictional admission. Physical Android performance is unverified.
