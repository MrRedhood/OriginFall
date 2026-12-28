# Finite volcanic surface materials

## Implemented scope

The independent game preview now offers five previously unreachable canonical
Stone Age raw material identifiers through its existing **Gather nearby** panel:
`andesite`, `pumice`, `rhyolite`, `scoria`, and `tuff`. These are existing
catalog entries, not additional catalog definitions or automatic supplies.

The 32 m geodetic loose-source cell has a single eligible material identity.
Only actual sampled terrestrial volcanic-caldera landform 17 can provide the new
material types; a stable seeded lattice selects the type and 10–22 abstract
accessible stock units. No second material is granted from a cell and no old
basalt, limestone, cobble, sediment, raw freshwater, or litter definition
changes. This adds a game abstraction for loose hand-accessible material only.
It does not model real rock formation, extraction procedures, excavation, tools,
ore metallurgy, mineral grade, or mine reserves. The existing 7,894 atlas metal
deposit features remain read-only and not harvestable inventory.

The unregistered source and daily quote are read-only until the accepted
player action. The existing preview permission, 160 m reach, canonical resource
era, destination capacity, owner/day boundary, and stable request validation
still apply. Manual collection represents hand pick-up, not a simulated
humanoid tool or labor system. No new authorized technology, tools, or labor
are invented. The stored material amount is independent of visual art.

## Transaction and game time

Only three abstract units per actual in-game day may be collected from each
new caldera cell, with a smaller amount if stock or destination room is limited.
A successful transfer debits the finite site and produces exactly one upstream
production receipt (the existing `loose:seed:request_id` lane); a rejected
destination rolls back the debit and leaves the new daily counter unchanged.
Replays have no duplicate transfer; conflicting request IDs are rejected.
The source does not regenerate. Advancing the real game calendar permits
another daily collection quota, but cannot restore exhausted stone. The quota
is per site, not a simulated per-individual daily labor budget.

Loose-source snapshot schema 4 includes the new site-only `daily_taken`
counter and its latest collection day. Schemas 1–3 continue accepting the
previous compatible stock definitions; schema 3 still permits historical
bamboo. Existing site and receipt validation remains intact. A new site
must match its deterministic geography, canonical definition and finite
capacity; its earliest/latest receipt days must match its materialization
and latest collection dates; all accepted quantities must sum to the consumed
total, every prior day must respect the quota, and the latest day total must
equal its saved counter. Only new material sites may contain that counter.
These checks apply even where an altered receipt ledger balances total stock.

No changes to the independent session, UI dispatcher, OriginAI, resource
catalog, geographical feature inventory, or rendering-assets authority are
required for the source owner. The existing nearby panel lists available
units and shows the new source wording explaining scope and time limit.
Recipe availability still depends on actual valid station, technology,
owned inputs and work; access to raw materials alone does not unlock those.

## Verification

Actual Godot 4.8 headless, independently generated seed 20261228, normal
(non-test-mode) independent game owners and existing Gather nearby panel.
`tests/verify_caldera_sources.gd` passed 162 checks: all five resource identities
from actual caldera terrain, UI collect signal to independent-session dispatch,
no supply on discovery, permission/era/range validation, forged source
identity denial, daily cap, exact production receipt and replay, atomic
forged-counter rejection, real checksummed save and restore, historical
over-quota receipt rejection, old schema 3 restore, calendar-controlled full
depletion and no regeneration. Observed one source per resource (79 units
combined): andesite 10, pumice 13, rhyolite 17, scoria 19, tuff 20.

Existing `tests/verify_loose_sources.gd` (finite stone/water/plant transfer,
deterministic budgets, save/restore) and `tests/verify_reed_pool.gd` (37 checks,
legacy schema 1 migration and shared reed stock) also passed unchanged.

These are host software tests of the independent game logic and UI panel, not
Android device FPS, graphics quality, or full civilization integration proof.
