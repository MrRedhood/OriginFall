# Finite marine shore debris and exact storage depots

OriginFall's V2 virtual world now recognizes two distinct Stone Age game
stock IDs: `coastal_beach_pebble` (Stone and earth) and `coastal_driftwood`
(Tree products). Neither resource substitutes for a river pebble, river
wood, generic stone, harvested log, or any existing building material.

## Geography and collection

The source extends the existing loose-source resolver only on cells that
were empty under every prior source policy. It requires an actual dry beach
(biome 12, elevation 0–2 m), at least 128 m from freshwater and a sampled
walkable marine approach within 96 m. A stable hash of the world seed and
32 m source-cell coordinates selects a conditional resource and finite
initial capacity: 6–10 pebble units or 4–8 driftwood units. No regeneration,
quarry, felling, ocean-water extraction, or guaranteed discovery occurs.

Nearby collection and named-citizen area collection share the same finite
loose-site owner, maximum three stock units per site per game day, current
safe dry access, occupancy checks and exact receipt IDs. The latter uses
original 160 m settlement reach and one named adult per selected source
cell. No stock is credited merely by reading a guide or placing a blueprint.

## Paid original construction roles

- `BLD-001735` Beach Pebbles Drying & Stockpile Shelter: original Neolithic
  Industry gate, original 10×8 m paid plan, 120 owned pebble units total,
  maximum 24 per reserved lot. Holds already-collected dry stock only.
- `BLD-001828` Driftwood Intertidal Storage Shed: original Neolithic Storage
  gate, original 5×4 m paid plan, 60 owned driftwood units total, maximum 12
  per reserved lot. Holds already-collected detached coastal wood only.

Each must be placed on dry land with an actual marine approach within 160 m.
An old inland shell remains a historical exterior rather than getting a
new inventory or logistics entitlement after loading. Deposits, retrievals
and local loading buffers use existing reserve/consume/release receipts.
There is no automatic drying or conversion recipe, additional fuel bonus,
regional voyage, or free stock. Original authored asset identity and source
geometry remain preserved.

## Verification intent

`verify_coastal_debris_session.gd` uses seeded genuine source cells,
actual named search workers, finite exhaustion, actual paid site gates and
construction, exact reserve/custody and save restoration; no fixture-credit
of either new coastal resource. Generic ordinary maintenance/construction
inputs and citizen rations are explicitly labelled test fixtures.
