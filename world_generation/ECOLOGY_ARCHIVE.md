# Bounded persistent ecology archive — first safe slice

## What is implemented

The independent game ecology remains one authoritative local simulation, not
OriginAI. Existing living actors, edible biomass, plants, water/plankton and
carcass stock remain resident and continue their existing detailed/reduced
offscreen simulation. **No living region is frozen or represented by a fake
population counter.** Only records with no further biological/resource work
can become cold:

1. Inactive fauna that actually died, have health zero, a valid death/lifecycle
   record, and completely consumed carcass stock. The exact entire actor is
   retained by stable ID as an independently compressed, checksummed record.
   Original species, position, genealogy/lifecycle, owner, history and carcass
   accounting remain queryable via `entity_record(id)`. The terminal record
   leaves the working movement/feeding registry only after cold storage accepts
   it. Global represented deaths and all inventory counters remain unchanged.
2. Inactive terrestrial ecology patches with no actor occupant, plant, plankton
   capacity, stock, consumption or regeneration. Their exact coordinates,
   previously-generated flag and last clock are saved in a compact cold
   journal. Rehydration reconstructs the exact zero-stock row, not new stock.
   Separate loose-source authority is unaffected. A previously materialized
   patch cannot respawn native fauna; a genuinely untouched patch is eligible
   for first materialization only through normal seeded admission.

A new deterministic native cohort is calculated completely before mutation.
When resident capacity is insufficient, **no partial cohort is created and
the patch remains ungenerated**. A later valid retry admits the complete
actual deterministic set. Plant admission also prechecks the bounded remaining
baseline stock capacity and restricts automatic candidates to their own exact
patch; no partial capacity-marked baseline is deliberately lost. The earlier
implementation could mark a capped partially admitted patch as permanently
generated. We do not retroactively invent its missing historical inhabitants:
such a legacy empty patch is not eligible for cold materialized retirement
unless the exact expected seeded IDs already have real records.

## Bounds and lifecycle semantics

Resident limits remain 512 patches, 4,096 animal records, 50,000 plants (and
the existing patch-local baseline/explicit plant caps). New cold limits are
8,192 terminal actor records, 8,192 empty retired patches of which at most 512
are previously materialized. Each terminal record has at most 16,384 raw
bytes; total base64 archive payload at most 8 MiB. Compression uses deterministic
DEFLATE, checksum per record and bounded exact decoding. No runtime external
database, cloud service or additional authoritative stock ledger.

`compact_inactive(budget)` scans only bounded existing cold candidates with
persistent deterministic cursors; at most 256 work units and eight expensive
procedural patch checks per call, never mutates a pending ordered actor,
plant or daily queue. Under resident pressure, explicit region activation
performs bounded compaction with desired region protected. A full archive or
noneligible resident remains in its original authority and capacity is
reported honestly; no silent deletion. Current active/inactive semantics
remain the existing explicit simulation-interest mechanism. Terminal archives
need no elapsed-day catch-up because death and consumption are final, and
zero-capacity patches cannot regenerate resources; living or stocked inactive
regions require a future genuinely conserved hierarchical simulation and are
not archived by this slice.

`population_summary()` distinguishes living individual/record count, resident
terminal records, archived terminal records and represented deaths, carcass
stock, resident/retired/historical patches and packed bytes. It scans the
fixed-size resident registry, so use on a low-frequency HUD/inspection update,
not per render frame. For simple counts the existing registries and archive
counts are cheap. `owns_entity(id)` includes historical cold records and
admission rejects reused IDs. Archived actor validation checks actual seeded
native membership/species, stable birth receipt or managed/test admission,
nonoverlapping resident/archive IDs, exact terminal/carcass condition,
lifecycle, patch origin and represented death conservation. An invalid
archive is rejected before changing the live world.

## Exact persistence repair

The archive uses the existing schema-1 ecology snapshot as an additive
optional `archive` record inside the combined schema-3 two-generation file.
Old saves with no archive remain accepted. The current independent save
owner retains its checksum/atomic replacement and cross-owner validation;
there is no second file or uncoordinated archive journal to reconcile.

Actual tests identified a separate legacy JSON issue: Godot's decimal
parser sometimes changed a full-precision native/managed actor coordinate
by one ULP, e.g. -0.39629363090848363 became -0.3962936309084836. Terminal
records therefore encode noninteger doubles by their exact eight-byte bits.
Resident snapshots now carry an additive, bounded, **save-only** IEEE-754
precision companion for all noninteger actor float fields and the partial
daily fraction. The legacy numeric fields remain present; exact bits are
accepted only if the numeric value is either the original or exactly the
result of Godot's decimal parser for that value. Restore validates complete
paths, known actor identities, finite bits and bounded entries before applying.
It never rounds or reconstructs a moving actor coordinate. The companion is
derived, excluded from semantic state hashes, and is not a duplicate live
authority. Old saves without it retain earlier compatible numeric semantics;
missing old binary precision cannot be magically reconstructed. New saves
preserve exact moving actor state and pending day fraction across JSON and
different work budgets.

The combined world save cap remains bounded: large archives/large resident
states can hit the existing save limit and must fail explicitly. No claim of
unlimited planet coverage, millions of simultaneous live agents, full
regional LOD, or verified physical Android RAM/FPS. Those require a later
architecture for active/stocked regions, not cosmetic archive flags.

## Actual tests

Run using Godot from the world-generation project:

```
godot --headless --path . --script game/tests/verify_ecology_archive.gd
godot --headless --path . --script game/tests/verify_animal_ecology.gd
godot --headless --path . --script game/tests/verify_living_ecology.gd
godot --headless --path . --script game/tests/verify_save_recovery.gd
godot --headless --path . --script game/tests/verify_station_expansion.gd
```

The cap scenario uses actual shared-world 4,096 resident records on the
reference atlas, explicitly synthetic managed stock admissions for the load
fixture, real native cohort identity, actual finite carcass consumption via
the ecology feeding function, and valid movement of live consumers out of
the retired patch. No test animals are admitted to the canonical player
world. Five fully depleted terminal native records are compacted; a deferred
three-animal native cohort then admits every expected ID once, leaving 4,094
resident records and five queryable terminal records. Raw canonical actor
JSON was 6,234 bytes; compressed ASCII record payload 3,820 bytes (about 39%
smaller excluding index/metadata). Actual 512 resident patch cap, bounded
empty-patch reclamation and exact rehydration are exercised; water stock
and all 56 actual plant records in the combined fixture remain unchanged.
Old snapshot restore, no respawn, archive checksum/byte limit, overlapping
identities, forged live archive, nonexistent seeded slot, death counts,
precision corruption, pending daily replay under different budgets, exact
combined save/reload and prior requirements are covered.

Godot 4.8 stable Linux local final regression: 600 checks / 0 failures,
16.272 s entire multi-scenario suite, peak process RSS 415,688 KiB. This is
not per-step performance or Android phone certification. Existing animal
ecology/predation conservation, living forage/birth (actual day 285), combined
save recovery 55 checks, and current 457-recipe/95-definition station expansion
184 checks also passed. The latter needs the pinned production compatibility
manifest in the project data directory; never weaken predecessor assertions
or bypass the manifest when copying isolated QA projects.

Release run on the same final source: 600/600, 13.928 s, peak RSS
415,656 KiB. The actual empty patch-cap fixture reclaimed eight resident
slots; complete five-record archive map including checksum/index metadata
was 4,516 JSON bytes versus 6,234 raw actor-record bytes (~28% serialized
reduction for this small fixture). The exact binary precision companion for
4,094 resident actor records measured 670,445 JSON bytes; this is deliberate
save-file overhead, not a claim of equivalent runtime RAM usage. Runtime
actor state itself has no companion copy. The final release log is
`archive_release.log`.
