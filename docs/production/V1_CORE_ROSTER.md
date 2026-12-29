# V1 core asset roster and archive evidence

Baseline: OriginFall main
`fd578ad6116e1deff3721c3e2a64d5ede4eb6167`. This work creates no new art
primaries and removes no original asset file. Later optimization derivatives
must be staged separately with their original source bindings preserved.

## Exact source selection

| Item | Count |
|---|---:|
| Existing gameplay definitions retained | 118 |
| Verified existing exterior variants appended to shared shelter mechanics | 35 |
| Total gameplay definitions after runtime append | 153 |
| Shelter menu cards | 50 (15 original + 35 variants) |
| Building visual-backed definitions | 151 |
| Procedural path/road definitions (no GLB required) | 2 |
| Human citizen visual archetypes (all 5 founder bindings + 6 life stages) | 26 |
| Core animal visual models | 20 |
| Selected vehicle visuals (art only until actual transport authority) | 20 |
| Core visual primaries | 217 |
| Exact additional primary animal life-model dependencies | 4 |
| Dedicated juvenile dependencies (not new primaries) | 10 |
| Existing natural resource/flora/terrain visual dependencies retained | 313 |
| Physically checked selected canonical GLBs | 143 |
| Raw canonical selected GLB bytes | 246,879,352 |
| Existing resource icon PNG dependencies | 24 (5,293,396 bytes) |
| Archived primary IDs | 3,709 |
| Archived age variants | 22 |
| Original tracked asset files retained/indexed | 7,596 |

The 217 core selection is within the requested approximate roster, but cannot
be represented as an export of only 217 visual IDs: the currently working
natural/animal systems have 313 natural and four additional exact primary
lifecycle dependencies. The ten juvenile models are not primary IDs. A raw
selected GLB may still include other nodes in its shared pack. The stage
therefore preserves existing dependencies rather than silently breaking
gathering, wildlife births or recipes.

The 143 selected canonical GLB files were checked for actual bytes, checksums,
GLB headers and approved node bindings. Against the separate exact 684
logical source GLB audit (1,155,334,360 bytes), selected raw GLBs are 78.63%
smaller; this compares source GLB selection, not actual APK, decompressed
memory, VRAM or physical-device frame rate. Export/texture/geometry stages
must provide those separate results.

## House variants

Existing source art already includes many distinct houses; selection uses
35 art variants from seven existing packs:
`Adobe_Courtyard_Homes_131`, `Oasis_Family_Houses_132`,
`Timber_Longhouses_128`, `Steppe_Longhouses_153`,
`Earth_Block_Cottages_152`, `Alpine_Stone_Cottages_136`,
and `Forest_Edge_Lodges_130`. All ten
`BLD-001301`–`BLD-001310` are represented.

`v1_variant_definitions.json` maps to established in-game housing mechanics:
`BLD-000015` (courtyard mudbrick), `BLD-000014` (timber longhouse),
`BLD-000012` (adobe brick), `BLD-000013` (fieldstone cottage). Each
variant retains the exact cost, labor, capacity, era, technology, wear,
maintenance, and site rule of its approved original archetype. The asset's
actual measured R0 dimensions become its width/depth; site reservation
never shrinks and includes conservative centered-origin extents of every
construction/damage/LOD state. No stage is allowed to place a larger visual
without an adequate footprint. Biome names in the catalog are authored art
context, not new simulated bonuses or new terrain restrictions. Three
asymmetric art variants require slightly enlarged placement reservation
before pivot normalization. Exact pack role names are the distinct variant
IDs, not generic substitutes.

The 2,161 building visuals all have recorded geometry dimensions. Only the
151 selected art-backed definitions have an approved V1 mechanic; archived
buildings remain art references with no fabricated construction recipes.
Ground baseline: 73 selected art R0 bases differ by >0.001m from zero;
three source-confirmed intentional subgrade features (wetland hut piles,
stilt house piles, lined rainwater pit) are tagged, and 70 ordinary drift
cases are explicitly identified for derivative pivot cleanup. Two
procedural routes have no GLB base. The source roster does not pretend
geometry has already been optimized.

## Authoritative virtual fauna

The V1 roster applies only when the world adapter reports exact contract
`originfall.virtual_square.v1`. The existing species, habitat, lifecycle,
reproduction and ownership models remain authoritative; the full 156
canonical model metadata records are not altered. New seeded cohorts are an
intersection of the original terrain suitability result and 20 selected core
IDs. Unsupported sites remain empty; animals are never invented to fill a
biome. Selected species must have all possible canonical sex/juvenile models:
chick, drake, duckling, and existing boar juvenile plus ten dedicated
juvenile models. Non-core new managed admissions are rejected before stock,
entity IDs or receipts change. Older, separate spherical/native gameplay
paths still use the full existing policy. Optional high-poly close animal
inspection is disabled only in the new V1 virtual world.

The V1 ecology save stores an exact sorted roster-ID policy digest,
independent of texture/mesh bytes. Restore validates this digest before
mutation and validates every resident and archived actor against the
lifecycle closure. A future deliberate expansion must provide explicit
migration, not silently change a saved cohort's seed replay.

Godot 4.8 actual headless virtual seed 42981 test passed **245 assertions**:
100 geography samples across actual virtual terrain and 36 generated
freshwater centers; eligible subset coverage 81/87 dry land, 10/13 ocean,
32/36 lakes; actual bounded native cohorts; genuine managed duck receipt;
unselected turkey rejected without mutation; exact save/restore and
tampered/missing roster digest refusal. Pure roster tests passed 23 assertions,
including duplicated, forged, missing required model and invalid-path cases.
Legacy real spherical `verify_animal_ecology.gd` passed unchanged (33 native
records, lion/zebra fixture; exact deterministic hash); legacy
`verify_ecology_archive.gd` passed 600 checks. This is host evidence only.

## Reproducibility

```sh
python world_generation/tools/build_v1_core_catalog.py
python world_generation/tools/verify_v1_core_catalog.py
python -m unittest discover -s world_generation/tools -p test_v1_archive_payload.py
godot --headless --path world_generation --script res://game/tests/verify_v1_roster_policy.gd
godot --headless --path world_generation --script res://game/tests/verify_v1_virtual_fauna.gd
```

The generator needs original canonical art and metadata, not optimized
stage payloads. A separate exact-same-commit source checkout can be given
with `--asset-root`; `--required-paths` prints the selected file list for
sparse materialization. The verifier can run `--metadata-only` when
physical GLBs are unavailable; that mode does **not** claim pack QA.
Full physical catalog verification passed 1,778 assertions; metadata-only
verification passed 1,460 assertions. The archive inventory/restore
procedure is documented in `assets_archive/README.md`.

No physical low-end 3GB Android graphics validation, complete transport
simulation, whole-library gameplay coverage, or physical cold-payload copy
is claimed. Keep the preserved source and existing save modes intact.
