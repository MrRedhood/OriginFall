# Plant and crop profiles: actual access versus catalog potential

All **271 checked PLT exterior assets and 22 checked CRP crop assets** now
have source-backed reference descriptions, configured model form, game-day
growth timing, potential uses, habitat and explicit independent-workshop
availability. Names, canonical resource connections, search-index rows,
growth/stock capacities, visual assets, generation and simulation rules
are unchanged. A catalog row is not an instantiated resource or inventory.
The original catalog uses are informational game-design intent, not
real-world consumption, botanical identification or cultivation advice.

| Current coverage | Exact checked IDs |
|---|---:|
| Primary terrestrial generation (legacy/reference and new worlds) | 50 |
| Supplemental revision 1 (new generated nonreference worlds only) | 8 |
| Marine depth lookup only, no materialized underwater source | 2 |
| PLT catalog art/lifecycle only, no connected natural source | 211 |
| CRP crop art/lifecycle only, no natural spawn or player planting | 22 |
| **Total reviewed** | **293** |

The 58 possible terrestrial IDs are not guarantees of occurrence
on a particular seed or at an arbitrary location. Existing actual generation
continues to enforce terrain and climate constraints. Old/reference primary
plant identities are unchanged. The eight supplemental species occur in
revision-1 worlds only; their final rules are not modified by this profile work.

Exactly 25 plant types have at least one currently mapped player access
route (31 actions in total), including the eight supplemental plants.
Two more terrestrial plant types have later-era mapped routes, locked by
the current Stone Age workshop: date palm and fictional Ironroot. Thirty-one
primary terrestrial types have no mapped active or later-era player
collection. Biological edible/wood/nectar capacities and internal seeds
are not inventory or promises of player commands. Real harvests still
require exact geography, verified identity, reachable source, mature/
appropriate stock, current calendar boundary, and destination capacity.
No new player planting command, crop cultivation, resource stock or
technology is introduced.

Examples:
- Acorn-named oak art does **not** grant acorns. Its actual mapped routes
  are whole oak logs and finite oak branch/leaf sources. The catalog
  reference to acorns is separately labeled.
- Bamboo's finite partial-clump culm source and its 60 healthy game-day
  replenishment, and the common-reed shared aboveground pool, stay explicit.
- Prickly pear may be visible in an eligible terrain, but there is no enabled
  fruit collection route for its visual/biological archetype.
- Eelgrass and Deepwater ribbonweed have a separate marine lookup with no
  actual underwater plant materialization/harvest call.
- CRP crop catalog definitions and existing seed/edible mapping metadata
  are not proof that the player can cultivate, spawn or gather them.

## Presentation boundary

The PLT.json and CRP.json files now contain a derived, read-only plant_access
projection distinguishing candidate generation, current mapped actions,
and later-era mapped actions. The renderer/UI does not use this projection
to grant resources, create plants, govern stock or dispatch a collection;
all such decisions remain with the established finite owners.
asset_profiles.inspect carries the caller's actual observed scalars
without inserting default stock or claiming a live source. The plant
profile panel labels static biological capacities and actual observed
remaining edible/wood values as biology, not inventory. It labels
canonical links and recipes as catalog information with prerequisites.
Existing current-stock action feedback and instance-specific observations
remain intact.

## Reproducibility

The tools/build_flora_profile_truth.py utility rebuilds only the two
profile shards. Pass the approved botany document (plain markdown or gzip)
with --botany, and use --check for exact regeneration verification.
Run tools/build_asset_profile_search.py --check to validate the unchanged
search index.

The decompressed canonical botany document is pinned by SHA-256
ce1f1b4683ad0aa5630e3479a32a76faeb23a5b8caab0cc025fb12af5292f601.
Exact model form and lifecycle are from the existing plant ecology profiles;
exact province lists/rules from the environment and habitat definitions.
Resource sources and uses come from existing canonical production records.
Crop source/uses are enriched only by existing explicit resource bindings;
no fuzzy resource name matching. If specific crop metadata is missing,
its reference candidly remains general. The generator verifies that old
fallback plant pools are already within the current primary candidate set.

## Verification

The verify_flora_profile_truth.gd test passed **2,510 checks**:
all 293 exact IDs, stable biological capacities, source classification
and mapped/later-era action projections compared independently to runtime
habitat, production and actual finite-loose-source definitions. It also
checks all profiles' truthful visible text, bounded three-shard LRU,
catalog/observed distinction, exact copied observations and selected
examples above. The search index remained 4,082 exact rows (344,156 bytes).

Assembled reference selection/gather feedback passed 23 checks (two genuine
receipts, 12 stock units). Actual new revision-1 selected dandelion profile
passed 10 checks and transferred 10 finite units through the existing
owner. The complete asset profile suite passed 8,259 checks across all
4,082 primary/age variant profiles. The actual headless test may fall back
to a streamed candidate if ray picking is not available.
No Android FPS or game-wide flora availability claim is implied.

## Woodland revision 2 follow-up

See WOODLAND_FLORA_REVISION2.md for the additional four exact wild timber
candidates. The earlier figures describe the published revision-1 scope.
Historical revision0 and published revision1 are immutable; new generated
nonreference worlds use explicit revision2 with the same one-shot
supplemental density bound. Revision2 possible terrestrial IDs: 62.
