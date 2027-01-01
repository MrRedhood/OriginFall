# Exact species fisheries source gate — 2027-01-01

Read-only follow-up after the live spring-water and halite source acceptance. No fish stock, recipe input, asset identity, species profile or source route was changed in this review.

The actual independent compiler still lists four high-priority species meat IDs as reference-only resources, with no source kinds and no executable producers:

| Exact missing resource | Executable recipes requiring it after spring + halite | Exact species evidence in current runtime |
|---|---:|---|
| `atlantic_cod_meat` | 5 | No Atlantic cod animal identity |
| `common_carp_meat` | 5 | `FAU-000095` / `wild_95`: generic Carp only |
| `rainbow_trout_meat` | 5 | No Rainbow trout animal identity; historic generic Trout master-plan entry is not an admitted live model |
| `atlantic_salmon_meat` | 4 | `FAU-000093` / `wild_93`: generic Salmon only |

The original exact compressed fauna master plan (Git blob `dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2`) names Salmon, Trout and Carp, not Atlantic salmon, Rainbow trout or Common carp. The authoring script `assets/authoring/fauna/wildlife_aquatic_002/build_aquatic.py` also defines `FAU-000093` as generic salmon and `FAU-000095` as generic carp. Current species and asset-profile metadata match that scope. Their representative art, generic native habitat and lifecycle are not proof of any exact food species. The existing compact roster includes `PAN-000059` wild river fish school; that is a generic representative cohort, not a species identity or an exact visible stock count.

The current ecology owns finite **plankton** food in water patches, marine/freshwater movement, and generic aquatic feeding/births. `animal_ecology.gd.CARCASS_RESOURCES` only maps exact existing deer and rabbit species for carcass stock; `citizen_hunting.gd` does not authorize fish acquisition. An existing smoked/dried/preserved/package recipe and a fishing-related exterior therefore cannot produce the missing raw species stock. In particular `BLD-000631` still explicitly reports that verified fish catch, water quality and cold-chain services are not simulated.

## Safe next implementation

1. Add explicit independently authored gameplay species/cohort records for exact fish species, with habitat and temperature/salinity rules, real finite abundance and reproduction/renewal, without silently reclassifying existing generic saved wildlife. Cod requires a marine source; carp freshwater; trout cold freshwater; salmon requires explicitly designed freshwater/sea migration or a conservative verified freshwater source.
2. Use an exact admitted visual if available; if a distinct asset is needed, ensure a low-poly mobile LOD and profile provenance. Generic school imagery may represent a documented simulation cohort only after the exact species authority exists; never infer which species from the art.
3. Bind one actually operational fishing site with researched gear and named available citizen shifts, real shore access and bounded daily catch. Deduct actual adult/cohort biomass atomically before crediting the exact resource, preserving source and production ownership across save/load. Separate hunting, observation, plankton feeding and player stock.
4. Prove species/geography/worker identity, no cross-species catch, overfishing, realistic replenishment, access/season/time/gear gates, ownership/receipt idempotency, no false output on empty source and save migration. Then update source guide/compiler and measure the actual closure. Current compact V1 must not admit extra geometry or source IDs without its own verification.
5. Only afterward admit downstream fish landing/processing/cold-chain buildings with the same genuine stock and service needs.

The 19 affected existing recipe IDs remain correctly incomplete here, not another claimed closure. Two genuine new terrain source roots already implemented this morning close 43 separate abstract recipe-chain gaps; these four fisheries require additional real mechanics and were deliberately not fabricated. No remote API, fish stock fixture, generic species alias or production shortcut was substituted.
