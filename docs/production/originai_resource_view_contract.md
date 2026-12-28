# OriginAI v20 resource presentation, not shared inventory

OriginAI source `ad740b210c5d82285621ce61ac91394a8c261727` (spatial v20
ABI), OriginFall source `2b81786c9487cd5ea452e1360cb51dd95f893cb5`.
The native raw inventory and processed goods arrays contain 6 raw + 15
good slots. Native quantities are bounded unsigned integer counts; native
abstract mass is 3 for HandTool and ToolScrap, 1 for the other stocks.
This is not kilograms. OriginFall's immutable production catalog has
2,368 named resources, 476 recipes, schema 1, ledger `abstract_stock_unit`,
clock `game_hour`. No authoritative numeric unit crosswalk exists.

`game/scripts/originai_resource_view.gd` copies a single completed-day
entity or settlement snapshot: exactly 6+15 integer amounts, bounded u32
quantity/day, exact decimal u64 nonzero owner ID. The host must obtain both
arrays from the same idle native world/owner/day. Reject synthetic district
input; do not equate district reserves with canonical world inventories.
Returns 21 unique namespaced native keys, native counts and mass metadata,
and optional source-verified **semantic** candidate resource IDs for browsing.
Missing catalog links are explicit. No local `resource_id`, rate, stock
credit, transfer operation or authoritative inventory mutation is exposed.
Example: native TreatWater consumes raw water2 + fuel1 and yields potable
water2 + ash1, whereas the existing OriginFall potable-water route is
industrial, requires water treatment, and consumes raw water10 for potable8
plus loss2. Matching names are not proof of equivalence.

Actual Godot 4.8 `character_qa/verify_originai_resource_view.gd` loaded the
full production catalog through its actual immutable `OriginFallProductionCatalog`
class; **180 checks, zero failures**. The test uses crafted boundary quantities
in exact ABI array order, not a live native capture, and verifies all 26
semantic links against the actual catalog. Catalog SHA256:
`18787437020468c473e401786cdf098a10b834d6a7206fcf18cc7b0e1c1342e4`.
Evidence `verification/integration/native_resource_view.log`.
No recipe unlock, quantity conversion or actual shared gameplay economy.
Before integration, establish explicit authoritative ledger and versioned
atomic transfer/reservation/recovery across the two true units. Do not
automatically credit two stores or invent a conversion to make a demo work.

### Actual native stock receipt verification

The rebuilt exact ad740b2 Linux native v20 release was independently called
from `native/integration/verify_spatial_snapshot.c`. It created a synthetic
fixture world, gathered 3 native wood units and deposited 2 into an actual
settlement; same completed day 0, entity inventory wood1, settlement stock
wood2, unchanged before/after snapshot hash
`37dcf7d67db03163ca3853cbbd50c79d939a829ca802c5ed3ac181f48a4aaf90`.
The actual captured raw/goods arrays were projected through the actual
OriginFall immutable catalog in the 103-check spatial snapshot QA.
No OriginFall inventory was credited; no conversion was assumed. Retained
`verification/integration/native_spatial_snapshot.json` and
`native_spatial_snapshot.log` are actual cross-boundary receipts.
