# Natural flora coverage and safe additive migration

Audit of the current canonical natural visual bindings, environment profiles,
terrestrial habitat envelopes, plant lifecycle and production/gather mappings.
Reproduce with `python tools/audit_flora_habitats.py`; its JSON lists each
PLT entry, province memberships, exact mapped stock lanes and source file
SHA-256. The audit is static eligibility evidence, not a count of plants
actually occurring or guaranteed harvestable on a particular world seed.

| Current coverage | Count |
|---|---:|
| PLT visual entries (includes some orchard/cultivated forms) | 271 |
| CRP cultivated crop bindings (excluded from natural pools) | 22 |
| Other nonplant natural asset bindings | 20 |
| PLT IDs in procedural environment pools | 52 |
| PLT IDs with both terrestrial pool and climate rule | 50 |
| Marine IDs with candidate lookup only | 2 |
| PLT IDs absent from environment pools | 219 |
| Terrestrial candidate IDs with explicit gather lane mapping | 16 |
| PLT assets with at least one Stone Age mapped lane | 58 |
| Same with terrestrial pool + climate rule | 14 |
| Mapped early PLT without terrestrial pool/rule | 44 |

The 50 terrestrial candidate IDs are filtered by actual location, annual
temperature, moisture, altitude and winter condition. This is not proof
that each candidate occurs on all seeds. Eelgrass (PLT-000256) and Deepwater
ribbonweed (PLT-000288) have a separate ocean-depth candidate lookup, but
no production call site currently materializes either as a plant. The
219 absent PLT IDs include many genuinely wild species as well as
cultivated/orchard and specialty forms; their art or catalog entries do
not imply wild generation or player stock access. Actual loose resource
mappings (oak/willow/reed/bamboo) are evaluated separately.

## High-value missing natural sources

| Existing visual ID | Canonical plant | Present mapping or missing owner route | Provisional suitable terrain for a future reviewed supplemental layer |
|---|---|---|---|
| PLT-000002 | Wild pear | wild_pear | Temperate woodland edge, well-drained soil |
| PLT-000003 | Crabapple | crabapple | Temperate woodland/hedgerow; moist but not submerged |
| PLT-000004 | Blackberry | blackberry | Temperate woodland edge, open moist scrub |
| PLT-000005 | Raspberry | raspberry | Temperate wooded clearings |
| PLT-000006 | Blueberry | blueberry | Acidic temperate/boreal woodland and suitable heath |
| PLT-000008 | Wild strawberry | wild_strawberry | Temperate open woodland edge |
| PLT-000011 | Rose hip | rose_hip | Temperate thickets and sunny woodland edge |
| PLT-000027 | Hazelnut | hazelnut; hazel_rod requires separate exact owner | Temperate deciduous woodland |
| PLT-000041 | Dandelion leaf | dandelion_leaf | Temperate open grassland |
| PLT-000173 | Papyrus | canonical papyrus_stalk; owner missing | Warm freshwater marsh/river margin only |
| PLT-000260 | Water hyacinth | canonical water_hyacinth_biomass; owner missing | Freshwater aquatic layer, not dry land or salt water |

These are design hypotheses for the game's representative climate gates,
not verified real botanical thresholds. No crop, orchard-cultivar, or other
unapproved species becomes natural free stock. No marine or freshwater
aquatic source is recast as terrestrial litter. Actual dry crabapple and
rose hip recipes remain separately Neolithic-gated.

## Why not change the existing flora pool

The existing 16 m grid generates `PLANT:<seed>:<row>:<col>`, then chooses
its species by density and a deterministic index into the eligible ordered
pool. Appending/reordering pool entries or altering the existing density
changes old plant IDs' asset meaning and makes genuine historical save
locations fail the independent ecology validator. Even filling previously
empty grid slots without a version can change auto-admission priorities,
construction vegetation checks and the view of old saved worlds.

The exact packaged reference seed and existing saved generated worlds
must keep their previous candidate set. New worlds can later use a new
*explicit* supplemental flora revision, after the following coupled
changes are implemented and verified together. Do not enable it only by
checking the current app version or seed number.

1. Persist a bounded flora-generation revision in geography descriptor,
   combined world envelope/checksum identity and recovery compatibility.
   Legacy absent revision means 0. Preserve both known-good save
   generations, including missing/corrupt sidecar recovery. Restore a
   world's revision **before** creating ecology, chunks, construction
   vegetation cache or first viewport; a menu hint alone is untrusted.
2. Keep packaged reference world at revision 0. New generated worlds
   explicitly choose revision 1; old restored worlds continue revision 0.
   Future explicit migration is separate and never reassigns an existing
   plant identity.
3. Preserve the complete previous primary algorithm byte-for-byte in its
   semantics. Supplemental eligibility may fill only a grid slot where
   the prior algorithm verifiably emitted no plant. Use an independently
   pinned salt/version and reviewed canonical natural PLT-only table.
   Never let cultivated CRP or orchard-only stock into this layer by name
   matching. Keep sparse, low density and bounded per-chunk output.
4. Extract one authoritative pure exact candidate resolver shared by
   rendering and save/registration validation. Validate the exact asset,
   coordinate, revision, habitat and primary-slot absence; do not trust
   client IDs or duplicate/rename existing cells. Include flora revision
   in render snapshots, descriptor/environment identity and site-clearance
   cache/worker result identity.
5. Preserve deterministic stable ordering and existing primary priority
   in automatic ecology patch admission. Supplemental plants may occupy
   remaining bounded slots; explicit player selection still uses existing
   independently verified plant registration headroom. Partial resource
   stock uses only exact current owner mappings. No new stock on restore.
6. Respect existing building occupation, ecological stage, climate and
   measured asset geometry. A future explicit old-world migration must
   exclude occupied sites without silently deleting saved plant identities,
   changing existing construction status or injecting harvested stock.
   Aquatic species need a separately versioned depth/salinity-aware source
   and no dry-land collision/gather shortcuts.
7. Test revision-0 exact reference geography/render/plant IDs and genuine
   historical save/recovery (all previous regression suites); revision-1
   same seed generates identical supplemental IDs across chunk rebases;
   every previous primary ID retains exact species/position; suitable
   habitat source and prohibited wrong-climate/soil/water/source-ID cases;
   explicit ordinary resource transfer, lifetime/renewal, owner
   conservation, bounded auto-admission, renderer/site overlap, full
   save/load replay and actual menu new-versus-restore. Measure chunk
   time and resident memory before increasing coverage.

No flora generation, save schema, ecology identity or canonical resource
data was changed by this audit. It intentionally records a remaining
world-generation requirement rather than falsely claiming missing plants
spawn. See the selected-gather feedback improvement for the accompanying
independently verified player-facing fix.

## Related verified selected gathering UX repair

The selected-asset profile used to close unconditionally when a queued
gather operation completed, even when it failed or the player had already
opened a different profile. It now displays a compact inline pending,
success or error status; pending controls are locked synchronously against
duplicate presses and become usable after completion. An acknowledged
transaction refreshes observed live fields without rebuilding the selected
profile, clearing its scroll or changing its stable instance. Each card
open/close advances a presentation-only revision. Completion updates
only the matching original card revision and exact source ID, not a new
selection. This changes presentation and dispatch guards only; real source
validation, quantity, ledger, regeneration and calendar authority are
unchanged.

Actual assembled reference scene test: 23 checks passed, including invalid
species action with no request, queued status and button lock, duplicate
signal suppression, one exact finite source receipt, inline success,
repeat depletion error with no additional stock, second genuine source
queued followed by another selected profile, stale response isolation
and close reset. Two conserved actual bamboo receipts delivered 12
game-stock units; no fixture credits or simulated test-only source stock.
Headless run used a real streamed candidate and actual profile dispatch
(the test reports ray-pick availability separately). No physical Android
performance claim.

## Implemented first supplemental flora revision (additive follow-up)

Revision 1 is now enabled only when a **new nonreference world is created**.
Final curated source scope (expanded before first publication): PLT-000002
Wild pear, PLT-000003 Crabapple, PLT-000004 Blackberry, PLT-000005 Raspberry,
PLT-000008 Wild strawberry, PLT-000011 Rose hip, PLT-000027 Hazelnut and
PLT-000041 Dandelion leaf. Each has an exact existing canonical edible gather
lane, verified in its botany catalog and resource/gather metadata.
The new rule table is intentionally small, nonfictional, nonsaline dry-land
temperate habitat only. It adds these eight exact candidates to *formerly
empty legacy slots*; the original ordered pools, primary density, asset
mapping, coordinate grid, atlas, environment hashes, resource catalog,
plant lifecycle and save histories remain unchanged. No cultivated species,
new wood lane, papyrus/aquatic spawn or fictional stock has been admitted.

All historical counts in this document describe revision 0. Revision 1
can support **58 terrestrial candidate IDs** (50 historical +8 supplemental);
211 PLT entries remain outside all terrestrial, marine candidate and
supplemental rules. The reproducible audit now reports the supplemental
membership separately. The remaining catalog-wide habitat expansion,
including papyrus/hazel rod and freshwater aquatic plants, requires further
reviewed versioned rules and source-owner integration rather than mutation
of this pinned revision.

## Woodland revision 2 follow-up

See WOODLAND_FLORA_REVISION2.md for the additional four exact wild timber
candidates. The earlier figures describe the published revision-1 scope.
Historical revision0 and published revision1 are immutable; new generated
nonreference worlds use explicit revision2 with the same one-shot
supplemental density bound. Revision2 possible terrestrial IDs: 62.
