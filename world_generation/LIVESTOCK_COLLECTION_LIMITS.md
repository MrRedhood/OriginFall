# Livestock product collection limits

## Player workflow

In a completed, populated pasture/barn's Projects panel, open **Product collection limits**, choose a compatible product, enter a whole number, and apply it. Set zero to pause collection of that product from this pen. **Remove stock limit** restores the original unlimited collection policy. The panel displays current free settlement inventory and the active policy, while the editable draft survives ordinary refresh frames.

The list exposes catalogued products of living managed species, plus existing limits that can be cleared when the relevant animals have died. The authority accepts only real completed, structurally ready managed plots and products supported by their livestock catalog. No new product, building or visual ID was introduced.

## Actual transaction semantics

- The existing daily husbandry owner still decides whether a worker served the animal, its preceding ration was satisfied, and whether the individual qualifies biologically to produce a particular good. It still enforces known resource/era gates.
- For an explicit per-pen limit, collection is bounded by `max(0, limit - free_stock - earlier_same_day_product_proposals)`. A group may collect fewer goods when only part fits. Existing deterministic priority/rotation controls ordering. Other pens, imports and recipes may raise free stock beyond a pen's selected limit later; this is not a global warehouse restriction.
- Setting or removing limits does not change pre-existing goods, food/water rations, grazing, keeper assignments, lifecycle, breeding targets, animal health, conception, births or mortality. The existing atomic transaction debits actual feed/water and credits only accepted product receipts.
- The policy can change only at the existing authoritative settled-day command boundary. No separate clock, receipt, owner, worker or background job.
- `1,000,000,000` represents unlimited, matching the hard stock ceiling. Defaults are absent from the save, preserving prior schema-1 canonical hashes. Explicit limits (`0` through `999,999,999`) are integer-valued; unknown/incompatible resources and invalid/noncanonical saved maps are rejected. The per-pen map is bounded by the existing compatible product list.

## Verification scope

`game/tests/verify_livestock_economy.gd` exercises actual cattle in two constructed compatible plots; no fabricated animal condition or product stock. Both pens set the same ceiling. The ordinary branch produced four cattle-manure units; from a starting free stock of three, the cap of four admitted just one. Pausing both pens held stock at four; clearing the policy later restored collection to eight. The fixture verifies unchanged animal records, ownership, rations, keepers, and forage, actual stock/receipt reconciliation, and JSON restoration. Full-session checks exercise a real 640×320 mobile UI touch path, command validation, full save tamper rejection, and canonical reset.

This is a city-builder production control, not a veterinary care or slaughter system. No physical Android performance or battery claim is made by the host regression.
