# Supplemental natural flora revision 1

## Scope

A first conservative supplemental layer for new procedurally generated
OriginFall worlds now adds eight source-verified **wild** catalog archetypes:

| Visual ID | Exact existing gathered stock | New habitat gate |
|---|---|---|
| PLT-000002 Wild pear | wild_pear | Temperate woodland and suitable alluvial valleys |
| PLT-000003 Crabapple | crabapple | Suitable temperate woodland/alluvial valleys |
| PLT-000004 Blackberry | blackberry | Temperate woodland, suitable alluvial valleys and terraces |
| PLT-000005 Raspberry | raspberry | Cool temperate woodland and suitable alluvial valleys |
| PLT-000008 Wild strawberry | wild_strawberry | Temperate plains, woods, alluvial valleys and terraces |
| PLT-000011 Rose hip | rose_hip | Suitable temperate woodland, alluvial valleys and river terraces |
| PLT-000027 Hazel | hazelnut | Suitable temperate deciduous woodland |
| PLT-000041 Dandelion leaf | dandelion_leaf | Temperate plains, prairie, woodland and suitable alluvial valleys/terraces |

The exact finite edible stock lanes were already defined in the production
catalog and gather bindings; the missing component was procedural
generation. The original 50 terrestrial candidate IDs are not changed.
New generated worlds can therefore have 58 candidate IDs, with actual
occurrence still depending on seed, biome, altitude, climate and moisture.
No CRP crops, cultivated orchard-only forms, papyrus/aquatic species,
hazel-rod harvest, unsupported wood lane, additional material units or
new recipes have been added. This is not the full planned flora catalog.

The new table in `habitats.gd` uses explicit representative in-game annual
temperature, winter condition, latitude, moisture, altitude, nonsaline
dry ground and province checks. Fictional terrain, ice, deserts, ocean
and unsuitable climates remain excluded. These values are balancing
envelopes and not a real horticultural cultivation guide.

## Identity and generation invariants

The original ordered legacy pool, primary density, 16-metre global plant
coordinate grid, original salts, terrain, atlas and resource metadata
remain unchanged. Revision 1 selects a supplemental entry only when the
exact original primary algorithm would return no plant, using independent
density/pick salts and a conservative 0.12 empty-slot density. It emits
the same stable `PLANT:<seed>:<row>:<col>` identity format, with no
overlapping slot or changed meaning for any historical plant. A signed
scalar resolver returns positive primary species IDs, negative
supplemental species IDs or zero for no candidate. The same pure
geographical resolver is used by natural rendering and the independent
ecology save validator; explicit registration still regenerates and
verifies the actual candidate within reach, rather than trusting the
client. There is no additional stock owner or full-world allocation.

Automatic ecological patch admission keeps every primary candidate ahead
of supplemental candidates, preserving the existing primary ordering and
bounded registration limit. Explicit selected source materialization
continues through existing bounded verified plant headroom. Measured
vegetation site-clearance jobs/cache include the flora revision. New plants
obstruct physical footprints according to the existing actual measured
mesh, even when not rendered. A species without a supported wood lane is
not magically clearable; select another site as for existing unremovable
large vegetation. The renderer and source profiles reuse existing exact
art and canonical data, and the world guide explicitly explains that
these eight wild sources occur only in eligible new revision-1 worlds.

## Versioned world startup and persistence

The packaged reference seed is permanently revision 0. The existing
`World.new_world(seed)` default remains historical revision 0 for existing
code/tests. Actual menu **Start New** for a nonreference seed explicitly
opts into revision 1. On a **Load World** request the worker first generates
the physical geography, then reads the exact checksummed committed
save metadata against the generated seed, atlas hash and environment hash,
and selects the stored flora revision before the world is returned to
the scene or any plant, ecology, chunk, site survey or save-component
validation is initialized. The same bounded checksum decoder is used by
startup preflight and full save authority. No new-world sidecar is
required or trusted. The preflight releases its decoded payload before
owner initialization; it is an additional sequential save read, not
concurrent full-state restoration.

Old combined schemas 3/4 and old standalone ecology schema 1 have no
flora metadata and retain revision 0 exactly; historical writers stay
schema 4. New combined schema 5 and new standalone ecology schema 2
explicitly carry revision 1 and pinned flora-rule fingerprint:

`d0916f62162b8569b3926e49deb82ee3ecf298a7995ca25dc5b3f578d7f8232f`

The new geography descriptor schema 2 additionally retains exact physical
generator revision 1, and rejects forged/unknown revision metadata;
revision-0 geography descriptors remain original schema 1. Current/new
worlds and historical worlds with the same numeric seed cannot substitute
each other's saved state. Unknown metadata, tampering, a wrong source
species or a schema downgrade is rejected. No migration from existing
worlds to new flora is performed.

If a current file's checksummed metadata is unreadable, the exact previous
generation can provide the revision hint, but cannot auto-restore;
existing explicit previous-restore and save-recovered permissions still
apply. A different seed, atlas/environment hash or flora revision is
treated as incompatible; damaged bytes and both committed generations are
preserved. Mixed revision files are not a valid historical generation pair
because no migration between flora revisions is authorized. Future revisions
need their own pinned rules, compatibility and test fixtures; do not edit
this historical rule table in place.

## Verified evidence

- Four exact prior reference-region fixtures (520, 138, 502 and 50
  natural rows) were fingerprinted using the frozen previous implementation
  and matched byte-for-byte after this change. No supplemental plants
  appear in the reference.
- Independently generated revision-0/1 seed 1234567 has identical atlas
  and environment hashes. In tested chunk comparisons 1,771 original rows
  remained exactly unchanged and 398 supplemental rows occupied only old
  empty slots. All eight canonical archetypes occur in actual suitable
  geography and survive exact rebasing. Actual ordinary manual source
  selection produced exactly 10 game-stock units each of wild pear,
  crabapple, blackberry, raspberry, wild strawberry, rose hip, hazelnut
  and dandelion leaf (80 combined), with
  no fixture credits. The exact measured site survey sees the added
  standing woody plants and permits small groundcover without treating it as
  a tree obstruction. Remote harvest and unsupported wood actions were
  individually rejected. Wrong species/habitat, old revision and forged source
  identity are rejected. The test separately checks primary-first bounded
  automatic ecology admission and actual unsuitable terrain, plus individual prairie-only dandelion and
  cool-woodland raspberry eligibility discrimination (8,477 assertions).
- The historical fixture is **genuine old implementation output**, not a
  forged downgrade: `tests/fixtures/flora_revision0_progressed.json`,
  SHA-256 `6338a080d6a5f0225a190030aaf27452cd0399d4bf59af40c84ce436ef5e04d6`.
  On generated seed1234567, real oak, loose river and branch sources funded
  an elapsed completed splitting yard. At day6 it has 220 unreserved logs,
  an active production job, finite stock receipts and construction state.
  A revision0 restore continues that production exactly, preserves old
  schema4 and prior committed bytes, and actual menu load/recovery stays
  revision0. The generator test records the real no-fixture setup.
- Revision1 save/restore retains explicit schema5 and ecology2 metadata,
  exact ownership, source IDs and stock; prior generation recovery remains
  explicit. Geographic descriptors, corrupt metadata, same-seed cross-
  revision restore and another independent nonreference seed replay are
  tested in `verify_supplemental_flora.gd`.
- Actual menu old-world load/recovery and new/reference startup/reload
  regression tests pass without creating temporary reference plants or
  stocks. A real new-world viewport test verifies ordinary selected
  supplemental edible collection and inline profile feedback (headless
  import may use the actual streamed candidate rather than ray pick).
- Host benchmark, 150 natural chunk iterations per revision at the same
  physical geography: revision0 p50 8.315ms/p95 20.536ms, 2,139 rows;
  revision1 p50 8.245ms/p95 13.053ms, 3,012 rows (873 additions; maximum
  27 rows per tested chunk). This is a local Linux Godot headless
  comparison with concurrent host workload/noise, not a speedup claim,
  physical Android FPS or a guaranteed target. Row counts and max tested
  density are unchanged from the initial three-source prototype.
- Existing reference historical save recovery, actual Maple source
  identity/explicit admission headroom, environment/distribution, site
  clearing, bamboo source and 365-day deterministic replay continue to pass.

The initial three-source revision1 prototype was only local and not released.
Its tested rule hash was superseded before revision1 first publication; its
transient prototype save envelopes are intentionally incompatible. Never
mutate this final published rule table without a new revision.

Exact source data: existing canonical botany catalog entries PLT-000002,
000003, 000004, 000005, 000008, 000011, 000027 and 000041, their explicit
prior resource IDs, matching finite gather bindings and Stone Age resource
records. Common names represent game archetypes, not scientifically
calibrated exact botanical taxa. Acidic berries and other geographically
specialized candidates are deferred pending sufficiently specific habitat
validation. No new stock/recipe/source semantics.

No art assets, canonical resources, recipes, player entitlement system,
OriginAI integration, world-area/geometry changes or full flora-catalog
completion are claimed.

## Woodland revision 2 follow-up

See WOODLAND_FLORA_REVISION2.md for the additional four exact wild timber
candidates. The earlier figures describe the published revision-1 scope.
Historical revision0 and published revision1 are immutable; new generated
nonreference worlds use explicit revision2 with the same one-shot
supplemental density bound. Revision2 possible terrestrial IDs: 62.
