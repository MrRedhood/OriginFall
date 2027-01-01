# AG-W05 acceptance through the actual game owner — 2027-01-01

## Review of the separate contribution

Antigravity proposal at exact commit `2f64893a585aa09f3e8b4bf5d7aeee6cbb53acdb` provides a standalone Python `spring_water` owner and tests, not a live Godot feature. Its four original Python tests all passed when executed exactly in an isolated review copy. The proposal correctly identifies the highest-priority missing source root, exact resource identity, deterministic finite stock, worker collection, recharge, receipts and save persistence as the intended contract.

Directly installing a second Python/GDScript aquifer owner would duplicate the actual loose-source and production authority. Review also reproduced three gaps not covered by the original standalone tests: an arbitrary non-citizen string and two separate same-day receipts credited 12 units despite the six-unit per-shift intent; NaN terrain with caller-forced chance accepted a candidate; recomputing the saved SHA-256 digest allowed a full pool with prior extraction receipts. These are reasons to use the actual owner, not invalidate the useful proposal or claim a Python prototype was already in the game.

## Live acceptance, no duplicated count

The live V2 source is implemented through the actual seeded terrain, existing LooseSources, production ledger and Nearby UI. It requires real wet upland/downhill terrain, actual finite sparse stock, protected local conditions, immutable source provenance, existing receipt idempotency and cross-owner save conservation; no new stock authority or aquifer save format was created. This differs from the proposal's caller-supplied terrain and seasonal elapsed-day arithmetic. Real current weather freezes/closes the spring, and actual approved calendar steps can replenish at most two units. The manually accessible pool and new named-citizen path share exactly one source.

In the existing cultivation/wilderness menu, two additional area orders now allow citizens to collect spring water or coastal halite. The original six actions, order, one-to-six-cell dimensions, queue, generic source behavior and livestock escort exclusivity are retained. The new jobs:

- require a local selected area entirely within 160 m of the actual settlement marker and walkable sampled dry route (including save restore validation);
- resolve a real exact authoritative source inside the selected planar cell, never an adjacent stock, surface-water alias or fabricated source;
- use one existing idle named adult per visited cell, with a maximum six units per worker/day (salt shares its existing three/site/day limit);
- keep actual source coordinates in citizen travel presentation, do not create unrelated branches/stone, and may finish with no stock if no valid source exists;
- persist the worker ID on the existing loose receipt, validate the real citizen and historical age/death eligibility against the actual survival/family owner, reject duplicate worker-day receipts, and require the current-day named shift proof;
- preserve normal manual collection without a second pool. No new save schema or unconditional worker grant.

The tested marine margin also covers a real edge case where the selected 32m area's center is underwater, but the exact legitimate salt-crust point inside it is dry. The game surveys and walks to the true sampled dry source.

## Exact evidence

Godot 4.8 developer and Android compact V1 content policies both passed the actual focused named source gameplay tests:

`EXACT_SOURCE_AREA_QA checks=65 failures=0 tier=legacy`

`EXACT_SOURCE_AREA_QA checks=65 failures=0 tier=v1`

Across each independent policy's two actual 30-founder scenarios:

- Actual citizen camp-01 collected 12 spring-water units in two real game days; spring regenerated exactly two units.
- Actual citizen camp-01 collected six halite units in two real game days; zero regeneration.
- Existing current-day source proof, finite custody and worker identities restore through the actual combined save; forged far-off pending area, erased shift, fake citizen and duplicate worker-day action are rejected.
- Actual source-free local area search credited nothing.
- The original existing generic area/clearance regression still passed `CITY_AREA_QUEUE_QA checks=310 failures=0`.

Manual source regressions also passed in developer and compact V1 policies: spring 39/39 and halite 34/34. Combined source-only compiler showed 43 fewer executable recipe input-chain gaps in spring+halite together (325→282); spring accounts for 35 exactly. Do not count the AG-W05 standalone proposal's hypothetical 35 again. See [spring source evidence](spring_seep_acquisition_20270101.md) and [coastal salt evidence](halite_coast_acquisition_20270101.md). Full combined CI and physical phone validation remain separate.

### Premature private-dispatch defense

An additional narrow defense now prevents exact-source named shifts from being dispatched while the actual loose-source clock is still before the requested worker day, and rejects founding-day named receipt issuance. Actual completed-day dispatch remains unchanged. Both developer and compact V1 final named-source suites include the two extra negative cases per resource; the existing six generic worker orders retain their earlier behavior.

Final reruns: `EXACT_SOURCE_AREA_QA checks=69 failures=0` in each developer and compact V1 content policy; exact output quantities unchanged.
