# Finite bamboo source and visible-plant gathering

The existing authored Stone Age `split_bamboo_culm` recipe and canonical
`bamboo_culm` stock were previously inaccessible: the real bamboo plant
profile has no wood/edible stock lane, and nearby gathering only enumerated
plants that happened to have been automatically materialized. The existing
reference-world rainforest valley actually spawns PLT-000163 Bamboo;
its deterministic habitat/geography and lifecycle were not changed.

The existing loose-source owner now exposes a separate finite mature clump
culm stock (4–8 abstract units, deterministically by exact plant ID). Cutting
partial aboveground stock does not fell a clump or generate entire-tree wood,
edible stock, extra seeds, or another biological authority. The exact
source requires an actual living mature bamboo clump within the existing
160 m gathering reach. At most one unit may regenerate every 60 in-game
days from source registration, and only while the plant remains mature,
unstressed and growth-active; capacity is never exceeded. Dead plants
cannot produce or be harvested. All quantities are game-balancing units,
not real agricultural yields or a cultivation guide.

## Player access and data contract

The existing actual tapped-plant profile now offers exact finite loose
source actions for **the already supported oak branch/leaf, willow branch/
twig, reed whole/culm/fiber and new bamboo culm** routes. The profile and
nearby list consume the same centralized exact resource mapping. A selected
visible but not auto-materialized plant must pass the same actual
procedural identity, source species, coordinate, reach, boundary, and
bounded explicit plant-registration checks as an ordinary tree harvest.
The owner resolves and transfers only the exact valid source, and rejects
arbitrary resource requests or repeated depletion. No whole-tree felling
animation is triggered by a partial loose harvest. Nearby discovery
remains read-only and bounded; after depletion the source disappears from
the immediately available list. Root's existing separate player-facing
manual stock ledger, production provider and construction owner remain
authoritative.

Loose save schema 3 adds the exact bamboo source kind without changing
schema-1 or schema-2 historical definitions, receipt identities, quantities
or capacities. Readers validate both older schemas (including the shared
reed pool migration), reconstruct explicit source pool IDs and reject
current cutting sources disguised as an older save. The combined session
schema 4, recipe catalog 461, existing station/catalog/terrain and resource
IDs are unchanged. No OriginAI modifications/integration.

The scoped audit found papyrus, hazel and water hyacinth art/catalog records
do not occur in the current approved procedural flora/habitat rules; no
fabricated spawn, stock or habitat was added. They are future habitat
expansion and save-semantic migration work. Coconut husk remains a distinct
upstream supply gap; do not multiply stock by treating the edible fruit
lane as an independent husk grant.

## Verification

Actual seed 20261227 rainforest clumps (e.g. exact first instance
PLANT:20261227:68827759:115575382, initial4) provide 25 finite culm units
across five mature actual plants. The ordinary owner test, from empty
inventory, materializes each actual selected procedural plant without
synthetic stock, rejects forged identities and remote/repeated gathering,
collects real river/wood construction inputs, builds the actual Stone Age
splitting yard with elapsed labor, and executes two existing recipes for
16 green firewood from 20 bamboo culm units, 4 accounted loss. Pending
recipe and source saves round-trip exactly. Day59: no refill; day60:
healthy clump stock +1; actual calendar day365: original clump has died
and cannot be harvested. Final combined state restores exactly; all
external receipts derive from actual plant/gather or loose sources.
All 86 checks passed. One actual assembled viewport run succeeded with a
real imported bamboo ray pick, exact four-unit receipt and all 14 checks.
Headless concurrent streaming made the ray-pick timing unreliable in
other attempts; the stable regression uses a genuine streamed candidate
(with ray picking when available), the actual selected profile's Collect
Bamboo culm button and asynchronous owner processing. On the rebased
scene, all 14 checks passed (exact seven-unit receipt, real_ray=false);
forged identities, remote actor and repeated harvest remain rejected.
Existing generic actual ray/profile regression separately passed all 8,237
checks. No physical Android performance claim.
