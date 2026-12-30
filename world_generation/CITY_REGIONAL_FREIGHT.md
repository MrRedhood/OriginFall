# Regional freight: finite depot-to-depot logistics

The existing independent city hauling owner now admits a surveyed interregional
land corridor. The same construction, cache, production, named career and money
owners serve local and regional shipments. No extra settlement, independent
population, foreign buyer, currency grant, or second inventory is introduced.

## Player workflow

Build an existing operational loading depot (BLD-000751) or transfer terminal
(BLD-000761) and a suitable receiving depot in a different region. Stock a
reserved whole lot, assemble a supported sledge/barrow using real materials and
named voluntary workers, approach the source and open the existing haul panel.
The destination picker includes nearby local sites and up to 64 real remote
depots within 30 km. Review exact cargo, distance, travel shifts, capacity,
spoilage rate and OriginCoin fee before dispatch. Available workers, weather,
working receiving depot, and capacity determine whether a shipment progresses.
The source's return capacity remains reserved. Cancel before departure to unlock
the original lot; cancel in transit to return physically, with elapsed-time
spoilage and no teleportation.

Interregional corridors are bounded to 30 km, separate 10 km regions, and 64
historical endpoint pairs; each unordered regional pair permits at most two
concurrent jobs. Geometry is a deterministic straight dry corridor screened
every 25 m (maximum 1,201 terrain probes, dry bank margin, grade and biome).
No silent bridge, navigation around water or claim of road infrastructure is
made. Storms at sampled shift endpoints and midpoint defer actual movement.
Daily metres are 4,000 (sledge) or 6,000 (barrow), divided by actual terrain
roughness. Off-window cargo has no 3D object or physics; the existing presenter
projects only the real committed position within its local 160 m view radius.

Selected dried food spoils at 25 permille/day, supported storable crops at
10 permille/day, others 0. Loss is integer, capped by original cargo quantity
and charged exactly once at physical destination/return settlement, using a
consumed production receipt plus a new survivor cache reservation (none if all
lost). The available global inventory is never credited from transit. Existing
carrier and lot ownership checks, reservations and return capacity are shared
with local hauling.

Before currency, logistics have no monetary fee. After currency research,
the disclosed nonrefundable scheduling toll is ceil(distance/10 km) OriginCoin
from the actual public tax budget to the existing communal treasury. It is
not a foreign tariff, profit, tax rate, or monetary creation. Replays cannot
charge twice. A persisted activation serial excludes existing barter-era jobs
even if requested on the same day. Existing 12,000-unit money conservation
includes the fee debit/credit in its ledger.

Haul additive schema 2 and money additive schema 8 are used only when their
new history exists; previous snapshots without regional history keep their
existing schema and behavior. Restore recomputes corridor geometry, movement,
capacity claims, spoilage and monetary proof against actual sites and stock.
A derived day-indexed regional report exposes qualifying resolved jobs for
the journal without scanning lifetime history. Existing historical limits
remain: 64 carriers, 2,048 jobs, 24 concurrently active jobs, 32,768 worker
proof rows, 100,000 production receipts. Receipt exhaustion explicitly blocks
regional day execution before new work/spoilage. Future non-destructive receipt
compaction is necessary for indefinite civilization history.

## Verified component/real-terrain fixture

Run from imported project: godot --headless --path . --script
res://game/tests/verify_city_regional_haul.gd (single command). This fixture
uses actual seeded V2 virtual terrain, actual built depots and named crew
allocation, with finite deliberately labelled QA materials, not artificially
granted player stock. It exercises the actual HaulPanel endpoint, review and
dispatch action, owner JSON save/restore and replay with construction budgets
1/7/128. Exact cargo, stock, workers and money state compare; only the existing
floating-point building height JSON field has a 1e-9 m tolerance. Tested
stock/career/money/haul owner snapshots. The separate full-session test
below also verifies the ordinary save/workforce path. These are Linux Godot headless results,
not physical Android frame or RAM measurements.

Measured seed 20261230: regions 1509→1510, 12,000 m, 1111‰ roughness.
Food 24 dispatched day 24 and physically returned day 25 with 1 consumed
unit; durable oak 24 sent day 24 and delivered intact day 26. Currency enabled
after barter jobs; a 2-unit actual tax-funded fee for an undispatched cancel,
and a second 2-unit fee for a trip sent day 29 and delivered day 31.
Tax 24, total fee 4, public balance 20, treasury 11980, private balance 0,
total money 12000 conserved. Cargo source reserve, return/delivery, price,
replay, forged cargo speed/destination/loss/fee rejection, and journal day
index tests pass (120/120). Existing local freight, money, panel, presenter
and authentic historical migration tests pass locally.


## Verified ordinary full city-session scenario

The companion test `res://game/tests/verify_city_regional_session.gd` starts
with the authentic checksummed pre-modern save `schema1_research.json`
(SHA256 921b00f4338b6e38147895f99c1a90554ded8ec935d8287a6314c1a36342b12a)
written by historical commit 6f367a8; no developer fixture credit or
bypassed clearance checks. Uses normal geographic/plant gather handlers to
obtain 159 actual finite wilderness receipts, spends saved research points
on storage and currency, places both real depot blueprints, assigns real
citizen work, assembles the hand barrow, deposits the actual lot, quotes and
dispatches through Session.command_haul. The real Session.save file is
restored by an ordinary non-fixture Session.new reader while cargo is
in-transit. Actual owner replay from that file continues with work budget
1 against live budget 128, and the completed file also saves/reloads.
All 26 checks passed locally: seed -2026122917, alive 30 throughout, 12,000 m
region 1509→1510, 1573‰ terrain roughness, 3814 m per shift; requested day 25,
dispatched day 26, delivered day 29, exact 24 wilderness oak branches.
The actual 2 OriginCoin fee is funded by real taxes (66); public 64,
treasury 11936, private zero, total exactly 12000. File 252112 bytes.
Canonical authoritative cargo hash:
04167587af4acb183fd1fe639d3b0ebe6c39dd69184f3dfe8f99c90451565ba8.
This is host headless end-to-end simulation/save evidence, not physical
Android performance certification.


## Verified fault boundaries

The companion `verify_city_regional_haul_boundaries.gd` passes 139/139
checks. A real dry surveyed route through humid terrain closes on storm
day 56; an actual river crossing between dry endpoints rejects the corridor.
Withhold actual available crews for 41 days in transit: the complete 24-unit
dried fruit cargo eventually spoils, no destination lot is invented,
the exact consumed receipt survives restore, both return/arrival capacity
claims release. The test fills 99,973 additional finite labelled QA
production receipts, reaching the actual 100,000-receipt limit with balanced
stock, then attempts a near-arrival regional shift. The shift fails with
an explicit receipt-limit diagnostic, haul last_day stays 68, and exact
job/worker/escrow and stock snapshots remain unchanged. This is a simulated
finite data ceiling test, not a claim of limitless historical progression
or physical device stress capacity. Local host run 2.84 s.


### Historical movement chronology integrity

Regional restore replays complete named worker groups in their persisted
chronological order, using validated route speed, prior progress, direction,
actual day-specific climate, first dispatch date and exact completion date.
The independent-review regression injects one deterministic test storm on
day 23; live travel waits and the next honest shift occurs day 24. Moving
only that intermediate worker-history group to blocked day 23 is rejected
without mutating the previously verified owner snapshot. Real humid-route
storm closure is separately covered by the fault-boundary test. This
32-check chronology regression supplements the real terrain and ordinary
session fixtures; no local/legacy decoding rules are altered.
