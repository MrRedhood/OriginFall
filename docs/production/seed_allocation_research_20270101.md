# Field propagation-stock research — 2027-01-01

Two operational, ordered agriculture discoveries augment the existing field
cultivation boundary. Neither introduces a new building, asset, resource or
recipe, and neither edits past paid crop cycles.

| Research | Era | Cost | Prerequisite | Actual effect |
|---|---|---:|---|---|
| Seed Grading & Spacing (`agriculture_seed_selection`) | Classical | 3 | Field Cultivation Methods | Up to 10% less owned planting stock for a future field |
| Precision Seed Allocation (`agriculture_seed_precision`) | Industrial | 4 | Seed Grading & Spacing | Up to 20% less, replaces rather than stacks the first rate |

The integer planting bill is `max(1, ceil(area × (100-rate)/100))`. This
does not alter planting or harvest work, crop growth days, disease, weather,
season, soil/manure rules, crop type, or output quantity. It is an improvement
to allocation of the field owner's abstract stock units, not a guarantee
about physical seed counts. Both the ordinary sow quote and auto-sow's
protected reserve use that exact same calculation. No entitlement can be
supplied from the player's command payload. The normal school/research
clock and existing point rules are unchanged.

New histories record the actual applied 10% or 20% rate only if whole-unit
rounding really saved stock; older and one-unit crop orders keep the previous
normal save shape. The outer precision history schema is emitted exactly
when a discounted cycle exists. Restoring a saved reduced payment requires
an exact consumed reservation, chronological purchase, actual dated era
milestones witnessed by completed construction receipts, and prerequisites.
Existing no-discount snapshots remain accepted without a schema change.

## Local Godot 4.8 independent evidence

Existing adjacent suites:
- CITY_CALENDAR_RESEARCH_QA: 721 checks, zero failures.
- CITY_CROP_FARM_QA: 75 checks, zero failures.
- CROP_AUTO_HARVEST_QA: 258 checks, zero failures.
- CROP_AUTO_SOW_QA: 109 checks, zero failures.
- CROP_SOIL_SURVEY_QA: 25 checks, zero failures.

The new `verify_precision_seed_research_session.gd` uses actual V2 session
research commands, citizen labor, 24 material-paid houses to advance
ordinary era milestones, actual farm placement and the real farm UI
signal. It explicitly uses finite fixture stock, fixture-accelerated school
points and deterministic test weather (not a claim of ordinary early player
progression). In 100-tile fields, actual receipts pay 100/90/80 seed units;
a one-tile field still pays one. The 276 owned seed units leave exactly
five after all four orders. Automatic sowing refuses to take the 80 units
if seven must remain, then accepts once six are protected. Earlier
undiscounted and discounted plantings complete with the same 300 carrot
output; the smallest field produces three. Actual whole-session normalized
saves match after reload. Changing purchase days, removing advanced
research, changing a paid percentage or corrupting the schema is rejected
without modifying the live session. No new Android or physical-device
performance result is implied.
