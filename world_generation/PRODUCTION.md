# Independent production and resource catalog (manual development backend)
This module reads exact OriginFall canonical resource IDs from docs/originfall_resource_catalog_cumulative.csv (2,368 unique records in the inspected revision). Workstations reference exact already-checked BLD exterior IDs in docs/assets/asset_status.md plus ten checked PBL industrial IDs in docs/assets/priority_commercial_status_002.md and priority_commercial_status_007_008.md. The generator build_catalog.py links ordinary civilian recipes to those IDs. The rendered game assets remain independent from resource definitions. Quantities are integers in **abstract stock units**, deliberately not kg, m³, chemical stoichiometry, actual manufacturing proportions, food preparation instructions, machinery design, or validated real-world bills of materials. No weapon manufacturing, hazardous chemistry, medical treatment recipe or harmful process specifications included.

The initial dataset contains 364 production recipes, 268 distinct products, 228 leaf input IDs needing explicit authorized upstream source/trade and 19 skipped rough-stone candidates with no exact raw canonical ID. The 19 corresponding processed aggregate recipes are still supported from canonical externally supplied rough block. Runtime catalog validates every resource, workstation, technology, era, quantity, transformation stock bound and absence of dependency cycles. A resource with no recipe is not automatically obtainable or implemented; its own ecology, extraction, production or authorized transfer must supply stock. The 2,100 other definitions are metadata only for this catalog. A resource can be an ordinary natural source, imported component or future production gap. Earlier-era output resources are intentionally not silently relabeled when canonical input earliest era requires later eligibility (e.g. timber plank catalog currently Industrial). Each recipe has explicit missing-input explanation and time/labor. No claim that this covers the planned 10,000+ resource economy.

## API: pure read-only catalog
OriginFallProductionCatalog.new() loads res://data/production_catalog.json. valid and errors report validation, digest is the file SHA256. Query resource(id) returns copied {id,name,category,era,source,acquisition,uses,source_document}. Names and available ordinary source metadata use canonical data; hazardous/specialized guidance is omitted. resource_ids(), recipe(id), recipes_for_output(id), list_recipes(era="",workstation=""), workstation(id), technology(id), dependency_report() each return independent copies. Invalid IDs return empty records/lists. A recipe has:
- id: stable string recipe identity, separate from canonical input/output resource IDs.
- name, inputs, outputs, loss_units: finite abstract units explicitly debited/credited, total outputs never exceed input. Lost units are transformation loss, not actual mass or physical waste.
- era, tech, workstation: exact canonical era string, stable game capability tag, exact checked BLD or PBL ID. The authoritative player/world technology state decides actual eligibility.
- min_hours, labor_hours, max_workers: minimum elapsed game production hours and required worker-hours; not real-world process timings.

The catalog contains no inventory, no player, no wall clock, no movement and no scene dependencies. Player profile/inspector UI reads copies only.

## API: replaceable local production authority
OriginFallProduction.new(catalog) owns **only its development/manual sandbox inventory**, independent of OriginAI. No actual OriginAI integration has been performed. Future integration must replace this stock backend with the authoritative native OriginAI command/snapshot adapter; do not have two writers or mirror-spend both stock ledgers. UI uses one backend, never raw dictionary edits. Exposed inventory getter, inventory_snapshot(), resource(id), recipe(id), list_recipes(), recipes_for_output(), job(id), jobs_snapshot(), active_jobs(), reservation(id), reservations_snapshot(), station_busy(instance_id), available(id) return copied data/scalars. A construction adapter supplies actual authorized building instance, genuine technology unlocks, available labor and station operational state. This backend validates exact type, tech tag and era, but does not itself verify physical building operation, transport, workers, permissions or upstream stock ownership. Those are integration boundary preconditions, not claims of implemented population/economy.

Upstream stock credit_external(resource,quantity,receipt_id) is a trusted internal *transfer receipt*, called only after the actual upstream resource owner debit, or explicitly labeled synthetic scenario stock. It rejects repeated IDs; no player command exposes free credit. Public reserve_inputs(requirements,receipt_id), consume_reservation(receipt_id), release_reservation(receipt_id) allow construction to hold stock atomically and then consume or return exactly once. Production's private production: prefix prevents UI or construction from directly consuming job escrow. Receipts persist; their absence or mismatch is rejected.

quote(recipe_id,workstation,techs,era,workers,station_instance) yields ready/reasons/missing/recipe including quantities. start(recipe_id,job_id,workstation,techs,workers=1,era="Stone Age",station_instance="") reserves all inputs before creating a job. The empty station-instance fallback allows one manual fixture per workstation type; actual game UI must pass actual unique built station ID. Worker count can be zero via set_workers to pause. One active recipe per station. cancel returns unconsumed full reservation exactly once if capacity allows. Finished job consumes escrow, credits listed outputs, unlocks station. When output capacity is full it retains escrow and sets blocked_output until the actual capacity is freed. The production clock is authoritative game **hours** passed explicitly to advance_budget(target_tick,budget), not frames or real seconds. Caller coordinates with construction and other resource transactions at whole-hour boundaries. Partial hour blocks new mutation and persists cursor. max 2,048 concurrent jobs, 50,000 lifetime job records, 100,000 receipt records, 1,000,000,000 per resource and 10,000 work units per call. No cap is silently evaded; future bounded ledger compaction/segmented persistence remains a separate improvement.

Versioned command interface execute_command({api:1,action:"start",recipe_id,job_id,station_type,station_instance,techs,era,workers}) returns {ok,error}. Other actions "cancel" {job_id} and "workers" {job_id,workers}. Caller's construction/world authorization gate must set station ID, era, tech and worker allowance, not trust them from unvalidated player input. No network, cloud, external runtime or native ABI claim.

snapshot() schema1 records catalog_digest, clock unit, stock, upstream receipts, reservations, jobs and pending cursor. restore() validates whole payload before replacing any live state: exact catalog digest, typed IDs/counts, work, station locks, private job receipts, complete/in-progress/cancelled job status, current inventory reconciled from upstream and transformations. Altered resource catalog digest needs explicit migration; no silent reset. audit() independently reconstructs each resource balance, reports held stock and completed job transformation loss. This is integrity validation, not cryptographically authenticated saves or proof upstream did a debit. Atomic file persistence belongs to world save manager.

## Actual Godot QA
Run from world_generation:
godot --headless --path . --script tests/verify_production.gd
Actual Godot 4.8 headless QA:
- 2,368 canonical metadata records; 364 recipe fixtures all worked through finite explicit synthetic inputs, requirement gates, actual elapsed work and exact output reconciliation. 247 distinct products and zero dependency cycles; exact per-era fixture counts in tests/verify.log.
- Independent fixture logs → green firewood → dry firewood and bread wheat → flour → flatbread; actual output nine units and exact audit.
- Invalid era/tech/workstation, missing inputs, duplicate source receipts, duplicate reservation consume/release, private job escrow denial, pause/resume/cancel, station locks, blocked output capacity and recovery, deterministic budget chunking and exact mid-hour JSON save/load, forged stock and orphan receipt rejection.
- No player/UI wiring verified by this standalone test alone; no physical Android FPS, real extraction, transport, market, resource ecology or OriginAI economic simulation claimed.

The expanded catalog includes all 11 canonical eras, including Iron-era civilian finishing from already-supplied pig iron, Medieval decorative pigment/aromatic stock and modern civilian prototype component inventory batches. These are game abstractions with no smelting conditions, chemical processing, medicinal instructions or electronic design. 38 alternate industrial recipes use exact checked priority stations for sugar, spices, jam, pasta, dairy, coffee, chocolate, packaging, steel and civilian board assembly. Their product IDs are not duplicated, and construction must authorize an actual completed matching station. The exact catalog digest changes when adding definitions; old catalogs require explicit migration rather than silent loading under changed recipe rules.

The local core is connected to the actual independent preview; see INDEPENDENT_GAMEPLAY.md, NATURAL_GATHERING.md, LOOSE_SOURCES.md and CONSTRUCTION.md for UI, finite natural receipts, staged exteriors and the synchronized game-day/save contract. No native OriginAI integration.

### Verified global receipt ceiling and long-era blocker (2026-12-31)

The existing 100,000 global receipt cap covers external receipts and both
held/consumed/released reservations. The 50,000 job cap and 50,000 managed
livestock daily pen-history cap are separate. A host-only deterministic
benchmark used 50,000 actual acquisition / consumed-reservation pairs,
conserving one remaining stock unit. At the cap, both a new otherwise-valid
credit and a new otherwise-stocked reservation were refused without mutating
stock; audit and restore still passed. A two-receipt atomic rainwater
acquisition also refused with one receipt slot remaining. Both single-receipt
credit/reservation and two-receipt raw-water paths now give explicit receipt
limit messages, while ordinary duplicate IDs retain their distinct errors.
Reproduction:

```sh
godot --headless --path . --script tools/benchmark_city_receipts.gd
```

On the Linux Godot 4.8 debug host: 100,000 receipt rows; 8,278,032-byte production
snapshot; 105,760,740-byte increase in engine static memory for the live
ledger; append 1,170 ms, audit 128 ms, serialize 1,352 ms, parse 389 ms,
restore+audit 1,226 ms; process peak RSS 600,168 KiB. These are isolated
stock-owner measurements, not whole-settlement or physical-device performance.
The exact machine result is recorded alongside migration evidence.

The cap remains a material **long-era simulation blocker**:
- An illustrative single acquisition and one consumption reservation per game
  day already consumes 100,000 receipts in 50,000 days, about 137 years using
  the established 365-day research year, before other construction/work.
- Six continually accounting pens exhaust their 50,000 daily pen-history
  rows after about 8,333 days (~22.8 game years). The existing six-pen 600-day
  regression observed 8,965 actual receipts; maintaining that example's
  receipt rate would hit 100,000 in ~6,693 days (~18.3 years). This is a
  rate extrapolation, not a tested 18-year inhabited city or guaranteed
  minimum/maximum horizon.
- The 250-year no-school research fallback therefore cannot be certified on
  arbitrary active, productive cities yet. Raising a cap alone would grow
  memory and save size; dropping receipts would invalidate historical
  ownership and idempotency.

No destructive compaction was added. A safely versioned replacement needs
authoritative checkpoint balances, durable stable receipt/job identity
tombstones or equivalent replay protection, auditable source/owner histories
for construction, utilities, citizens, ecology, farms and husbandry, and a
tested migration plus corruption/resume/conservation proof. Until then retain
the exact bounded record caps and explicit transaction refusal.
