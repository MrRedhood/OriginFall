# Verified juvenile parental reserve care and play

This adds a deliberately bounded, nonhuman wildlife simulation behavior to OriginFall. It is not a literal milk production model, zoo-care scientific guidance, or a human/OriginAI reproduction system. Existing authoritative ecology, lifecycle, finite stock, movement and archive remain the owners of state. No new primary asset identities are created.

## Eligibility and time

Only actual female-parent-linked, individually represented, living juvenile mammals with a canonical birth receipt and dedicated, verified native nursing/play visual clips qualify. The child and mother must share species and ownership, the mother must be alive, adult/elder, safe and physiologically able to provide care. The scope is the 12 real wild mammals with the optional native age actions. The following windows are provisional **game-balance defaults**, not scientifically validated weaning ages.

| Species | Canonical base asset | Game care window (days) |
|---|---|---:|
| Polar bear | FAU-000009 | 365 |
| Giant panda | FAU-000010 | 180 |
| Wildebeest | FAU-000016 | 120 |
| Cape buffalo | FAU-000017 | 180 |
| Hippopotamus | FAU-000018 | 180 |
| White rhinoceros | FAU-000019 | 300 |
| Bactrian camel | FAU-000020 | 240 |
| Dromedary camel | FAU-000021 | 240 |
| Yak | FAU-000022 | 180 |
| Mountain goat | FAU-000023 | 90 |
| Alpine ibex | FAU-000024 | 120 |
| Moose | FAU-000027 | 150 |

Older, unsupported, group/cohort, dead, fictitious-parent, different-owner and visually fallback-only juveniles retain ordinary survival behavior. No invented parent identity, artificial birth, spawning, additional stock, automatic health recovery or instant travel is introduced. Additional mammal species need explicit review and genuine art before joining this whitelist.

## Accounting and motion contract

The transfer is measured in normalized hunger/thirst reserve units (0–1000), not kilograms of food or litres of milk. A successful event reduces child hunger by at most 45, thirst by at most 36; the mother's deficits increase by ceiling(6/5 × transferred units). The overhead is lost. Combined normalized reserves therefore cannot increase. Child daily relief is limited to 90 food/72 water; mother's aggregate cost across all children is limited to 144 food/108 water. Mother hunger and thirst may not be increased above 565/580, respectively. Critical danger, poor health and fatigue block care, and actual proximity is required (size-scaled radius 0.75–4 m). A child may use existing valid movement to approach its mother up to 60 m away, but no reserve transfer occurs before arriving within the actual contact radius.

Four deterministic subday nursing windows; in a detailed actor update at most one transfer per child/window. A coarse elapsed-day update offers its last window only; it never rewinds previously processed windows. Caps prevent duplicate care across scheduler budgets, save/load and fidelity modes. Normal independent feeding/drinking remains possible. The mother is not repositioned or compelled to choose an animation. The child bears toward the mother for the native `nurse` clip; stale visible care is downgraded if the mother is now too far away, unavailable or unsafe.

Play is a rare deterministic optional action once/day, only within 8 m of a safe real mother, while the juvenile is healthy, fed/hydrated, rested and not under immediate predator threat. It costs 22 fatigue, 3 hunger and 2 thirst units and creates no free benefit. Uses native `juvenile_play` once; no forced relocation. It is not repeated merely because new frames render.

## Persistence and compatibility

Per-actor current-day integer counters retain actual charged/received reserves, last nursing epoch and play day. Global cumulative `care_totals` persists six counters (food/water relief, food/water cost, nursing/play event counts); no new history growing per event. Optional care version 1 is emitted only when events occurred; old save snapshots without care restore without resetting existing state. Malformed care bounds, clocks, parent references, impossible reserve totals and forged archived care are rejected before assignment. Archived deceased parents preserve lineage but cannot nurse; no teleport, resurrection or resource minting.

## Actual tests

Run from the Godot project directory after actual animal GLB import:

```sh
godot --headless --editor --path . --import --quit
godot --headless --path . --script game/tests/verify_juvenile_care.gd
godot --headless --path . --script game/tests/verify_animal_ecology.gd
```

Verified 105 checks: actual deterministic lifecycle and atomic birth of two mountain goat offspring; correct lineage/model; detailed and aggregated nursing; exact transfer sums and caps across siblings; parent reserve, age, forged lineage and distance rejection; play charges and idempotence; save/load, malformed-save rejection, actual archived deceased parent; different aggregate work budgets replay to identical hash; all 12 actual Godot-imported juvenile native nursing and play clips selected and evaluated with changing bone transforms. The fixture transfers 120 food and 88 water normalized units at adult costs 144 and 108 over 3 nursing events, and records one actual play event. Existing animal ecology regression also passed. This is not physical Android performance verification or full zoological realism.
