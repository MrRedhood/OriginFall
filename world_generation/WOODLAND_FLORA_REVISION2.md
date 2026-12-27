# Supplemental woodland flora revision 2

Four already checked wild timber archetypes now have genuine natural
generation in **new generated nonreference worlds at flora revision 2**:

| Exact asset | Exact existing player stock | Restricted in-game habitat |
|---|---|---|
| PLT-000150 Ash | ash_log | Suitable temperate woodland and alluvial valleys |
| PLT-000151 Elm | elm_log | Suitable temperate woodland, alluvial valleys and river terraces |
| PLT-000154 Poplar | poplar_log | Suitable moist temperate woodland, alluvial valleys and river terraces |
| PLT-000158 Cedar | cedar_log | Suitable conifer/taiga cells within its conservative temperature/elevation envelope |

The existing approved canonical botany document explicitly lists these
four resource product IDs. Exact production resource records identify
ash/elm/poplar as temperate deciduous forest materials and cedar as
conifer-forest material. The existing gather mappings expose wood only,
all four ecology profiles have mature wood capacity 240 game units, and
the measured actual exteriors classify as standing trees. The four species
already have validated Stone Age splitting recipes (input 10, green
firewood 8, abstract loss 2). No art, resource definition, recipe,
technology, stock grant or additional owner is introduced. The common
names are game archetypes, not species-specific botanical calibration;
new conservative envelopes restrict nonsaline, nonfictional dry ground
by actual landform, annual temperature, winter, moisture and elevation.
No crops, marine assets, new bark/cone/resin actions or unsupported
biological capacities become player inventory.

## Immutable versioning and world identity

Historical revision 0 (including the packaged reference) remains exactly
as it was. Published revision 1 retains its original complete eight-entry
ordered rules, density/salts and exact fingerprint:

d0916f62162b8569b3926e49deb82ee3ecf298a7995ca25dc5b3f578d7f8232f

Revision 2 uses the original ordered revision-1 table followed by four
distinct woodland rules. The fingerprint binds revision number, parent
contract, exact new rules, algorithm and salts:

931dfb888c6d7466ed6c114751201e2b57aac51d9ecaa82c779964054543fc4a

Both supplemental revisions use the same one-shot 0.12 density gate
(salt 433) and deterministic species selection (salt 434), **only where
the exact old primary algorithm emitted no plant**. Existing legacy
primary coordinates, IDs, species, visual scale and all row values are
unchanged. No second density roll, no changed primary density, no second
supplemental layer. In a genuinely new revision-2 world, eligible species
selection is from the expanded table, so a coordinate which would have
contained an earlier supplemental fruit in a distinct revision-1 world
may contain a different tree. More eligible habitat can produce more
rows even though the per-empty-cell density cap is unchanged. Such new
worlds have an explicit distinct generation contract; they cannot
overwrite or load the old revision-1 save. The exact same numeric seed
is not permission to substitute another world revision. Existing seed
files are never silently replaced by New Game.

Actual Start New chooses current revision 2 for a nonreference seed.
Restore selects the exact checksummed revision metadata before creation
of chunks, plant admission, site clearance, rendering or full owner
validation. Revision 0 is still the default of the low-level legacy
generator API and the packaged reference. Save schema 5, ecology schema 2
and geography descriptor schema 2 already require explicit revision
and fingerprint; they now additionally allow the exact revision-2
contract. Revision-1 data is written unchanged; historical readers
strictly reject unknown revision 2. Revision-0 schema3/4 and ecology1/
geography1 readers and writers are unchanged. No version migration,
seed substitution, mutable world revision, or new save owner.
Previous-generation recovery is still explicit, including a corrupted
current file with valid prior revision metadata. Cross-version,
nonintegral, unknown or reference-seed revision metadata is rejected.

All plant candidate lookups continue through the shared seeded resolver
for rendering, actual finite registration, persisted state and site
assessment. Bounded automatic ecological admission keeps historical
primary rows first; view/site cache identities already include the
exact flora revision. No source is created by a profile/recipe alone.

## Evidence

- Exact genuine published revision-1 progressed fixture generated before
  any revision-2 code: tests/fixtures/flora_revision1_progressed.json,
  SHA-256 42346b222bc4ca9ab0afefe156467416fbfbda5c2edf43009808196817487623.
  Real dandelion stock10, real oak/river/branch construction, completed
  splitting yard, day6, 220 oak logs and a pending production job.
  The generator reproduces **identical bytes** and three natural-row
  hashes after revision-2 addition. Two independently frozen region
  fingerprints and old reference fixtures match exactly.
- New revision-2 actual source/owner verification: 4,224 checks passed.
  Across tested regions, 654 primary rows stayed byte-identical between
  revisions0/1/2; 211 supplemental rows were old empty slots and each
  met the unchanged density gate. Actual dry/desert/ice/ocean and
  wrong temperature/water/salinity/moisture/elevation checks reject
  unsuitable new wood sources. Bounded actual ecology admission
  preserves legacy primary prefix; same second seed replays exact rows.
- Four real reachable sources in seed1234567:
  - Ash: PLANT:1234567:45429334:21792889
  - Elm: PLANT:1234567:44190214:21330888
  - Poplar: PLANT:1234567:43242795:19989449
  - Cedar: PLANT:1234567:34937845:121102983
  Each whole-tree receipt is exactly 240 finite log units. Remote,
  altered species, old revision and repeated felling are rejected.
  Actual measured standing trees obstruct site before felling; their
  felled state does not. Real oak, branch and river stock fund actual
  elapsed yard construction; four existing recipes consume 10 each,
  preserve pending combined saves and produce exactly 32 green firewood
  once, with 8 abstract loss and 230 units of each timber remaining.
  No fixture inventory credits; external receipts from real owners.
- Revision-2 progressed fixture independently reproduced twice:
  tests/fixtures/flora_revision2_progressed.json SHA-256
  dafe7bf6019cf8b994dbb215138cb1e681b1508a284ec00cf9366e6de5b76ca5.
  Genuine day12, all four recipes complete; menu restores actual
  source-derived stock and preserves exact previous file. Corrupted
  current file does not install previous automatically; explicit
  recovery keeps revision2. Actual previous revision0 and published1
  menu recovery tests likewise passed.
- Actual new menu/reload 54 checks, old0 menu/recovery29, published1
  menu/recovery29, new2 progressed menu/recovery29. Original rev1
  exact regression 8,477 checks passed with historical rev0 save
  fixture unchanged. Real selected poplar profile/felling UI11 passed
  (240 stock, actual felled stage, no duplicate receipt), earlier
  supplemental edible UI10 passed; headless may use verified actual
  streamed candidate if ray pick unavailable.
- All flora/crop truth profiles 2,510 checks and full profile suite
  8,259 checks passed. Coverage: 50 primary, 8 revision1/2 supplemental
  edible, 4 revision2-only woodland, 2 marine lookup-only, 207 PLT
  catalog-only, 22 cultivated-only. Total 293 profiles; exact 62
  potential terrestrial candidates in revision2. Conditional player
  action projection: 29 naturally accessible archetypes, 35 mapped
  current routes in appropriate revisions, 2 later-era locked
  actions. On historical revision1, the four new woodland routes are
  unavailable; on legacy/reference both supplemental sets unavailable.
  Search index remains 4,082 rows, unchanged canonical resource IDs.
- Host benchmark at four actual source anchors, 108 iterations each:
  revision1 2,451 rows, p50 6.524ms/p95 7.602ms; revision2 2,571 rows,
  p50 6.531ms/p95 7.802ms, 231 new-wood rows in repeated measured
  queries; both max35 rows per tested chunk. This is Linux Godot
  headless generation with concurrent workload, not Android FPS,
  full-world population estimate, or guaranteed device performance.

No OriginAI changes, no extra density layer, no invented material
recipe, no actual physical Android performance or full catalog
completion claimed.
