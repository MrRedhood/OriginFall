# AG-W07 orchard lifecycle — acceptance review

**Reviewed revision:** `b0810db2a7a9c140f5be7244b7eff64351ae5a7a`, 2027-01-01.
**Disposition:** standalone proposal received and tested; **do not admit a second orchard owner**.
**Actual results:** upstream Python 2/2 passed. Eight adverse observations
reproduced by `probe.py` against the exact unchanged proposal. No runtime owner,
schema, asset, stock, research or recipe changes from this review. Godot actual
orchard source and registered regression suites inspected, not newly rerun here.
Exact reviewed-revision blobs confirmed against the inspected checkout:
`city_orchards.gd` 387ae8d3abf10fc9c07178742076ac2855850e05;
`cultivation.gd` 3b4ee5a091f08172d6f2564568dd9c3a1357d954;
`plant_ecology.gd` 258b1a67a02e0370762193aa80f0d76d39a96562.

## Existing implemented perennial authority

`world_generation/game/scripts/city_orchards.gd` is already integrated through
`cultivation.gd` (plant, harvest, daily bounded advancement, view, obstruction
and save/load), with 9 revision13 and 9 revision14 exact species (18 total).
It matches propagule/resource IDs and the exact `plant_ecology_profiles.json`
growth/germination/lifespan/edible capacity. It enforces Neolithic basic
agriculture research, current settled simulation/stock day, exact asset,
compatible biome, humidity, soil fertility, salinity, temperature, seasonal
planting, surveyed unoccupied dry land, and one owned propagule debited via
actual production reservation. Bounds: 64 historical records, 24 active
combined cultivation/trees, 150 harvests per tree, and 160m dry-land harvest
reach. Maturity advances only on suitable days (species-specific multi-year
period); fruit regrows across civil years only with sufficient suitable fruit
days and correct species seasons. One actual inventory credit is issued per
tree/civil year, 36 units in edible profiles or 12 for raw cacao/coffee
commodities with zero edible capacity. Living trees continue obstructing the
site after harvest. Expiry follows exact lifespan or failed juvenile deadline,
allowing the historical footprint to become available later.

The existing restore checks exact bitwise coordinates, correct site and
chronology, exact seed-debit receipt, weather-derived progress and maturity,
fruit years and exact dated stock credit, nonoverlapping occupation, and
rejects orphan orchard debits/credits. The independent-session restore
additionally checks `agriculture_basic` was purchased no later than planting.
The two existing registered Godot suites
`verify_perennial_orchards_rev13.gd` and
`verify_perennial_orchards_rev14.gd` simulate genuine multi-year growth,
mature seasonal harvests across two years, no duplicate fruit/plot, and
forged-save rejection. These are established runtime tests, not newly executed
in this standalone review.

Natural `plant_ecology.gd` separately owns plant growth, stress, finite
edible/nectar/wood, exact growth stages and age/felling/death checks. Do not
relabel those natural trees as a second cultivated-orchard inventory.

**Remaining actual orchard scope:** existing manually placed/harvested trees
do not yet have a genuine disease/senescence-dependent yield policy,
named citizen work orders for orchard planting/harvest/removal, or a
manual clear-and-timber/replant transaction for an existing living tree.
A mature living tree's occupation is respected, but expiry releases the
footprint without claiming timber. These can be additive improvements to
the existing orchard owner, not a replacement of its exact records.

## Eight independently reproduced defects

| Probe | Observed behavior |
|---|---|
| Failed planting consumes seed | Calling plant with base_fruit_yield -1 rejects after the debit; stock 2→1, zero trees and zero receipts. |
| Caller-defined species/resources/lifespan | Arbitrary imagined species, output resource, fractional thresholds and infinite lifespan are accepted, with 500,000 units of invented product credited after one day. |
| False caller season | OriginFall civil day 184 is January 1 in winter; passing caller string summer permits 10-unit fruit even though actual calendar is winter. |
| Disease batch dependence | Five one-day calls at pressure 0.2 produce disease 1.0/dead; one five-day call gives 0.2/sapling. |
| Age batch overshoot | 200 daily ticks stop dead tree's age at 100; one 200-day call leaves dead tree age 200. |
| Impossible rehashed save | After recomputing digest, restore accepts mature age -500, disease 1.5, negative stage threshold and a fake receipt for absent tree/unknown resource/day 999999/1,000,000 units. |
| Duplicate fruit | Delete worker-day set and reset harvested year, recompute digest, restore; same worker and day produces another 10 while earlier receipt remains. |
| Duplicate timber | Remove healthy mature tree for 8 (despite narrower narrative contract), restore after rehashing stage to mature/removing worker history; second removal gives 8 with original receipt retained. |

The supplied positive tests establish happy-path finite local sapling counts,
basic maturity and same-session duplicate protections, not production
authority, geographic occupation, exact crop identity or semantic restoration.
No actual inventory or named work owner is used. An unkeyed SHA-256 digest
does not prove a semantically legitimate state after a modified save is
rehashed. Restore must derive worker-day history and stock receipts from
actual event ownership rather than trust mutable parallel arrays.

## Concrete next acceptance

1. Keep the existing 18 exact profiles, propagule ownership, weather/calendar,
   site and occupation rules. If adding senescence, define exact profile
   parameters and apply them only to an additive accepted policy; grandfather
   authentic prior saves and immutable harvested credits.
2. Design orchard disease as deterministic per-day weather/neighbor/service
   condition with exact integer carry and chronological replay. Verify
   one-day vs bounded batch progression, no invented disease input/credit.
   Distinguish crop-field disease work (AG-W06) from cultivated trees.
3. Add explicit named orchard labor dispatch through the existing citizen
   workforce and actual stock owner, not a separate known-worker set.
   Planting failures must be atomic (no debit, receipt, worker or plot
   change on rejection).
4. If adding clearance/removal, select the exact occupied tree and accession,
   check site and workday plus actual willing worker, compute timber from
   a real exact profile with nonnegative finite stock. Credit once against
   a non-fabricated tree receipt; invalidate its fruit and obstruction;
   replant only after that authoritative removal/expiry. Do not also
   harvest the same cultivated tree through natural forestry.
5. Use additive versioned save evidence verified against day, unique history,
   research, occupation, worker and exact stock receipts. Recomputed digests
   must not authorize impossible growth, double fruit/timber, orphan
   receipts or future operations.
6. Verify legacy and current save migration, combined cultivation cap, real
   seasonal harvest, disease/age catch-up equivalence, exact one-time removal
   and replant, both compact/developer policy and actual mobile workload.
   Only then report newly integrated orchard functionality.

**Result:** no reason to add a parallel Python orchard ledger or claim any
new gameplay behavior merely from AG-W07. Record it as received, reviewed,
standalone-only and blocked pending additive authoritative work.
