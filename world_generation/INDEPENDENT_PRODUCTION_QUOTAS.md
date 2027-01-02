# Independent workshop repeat-to-stock target

The player may explicitly choose a completed operational workshop, one existing recipe, one of that recipe's actual outputs, a desired owned-stock threshold and an eligible manual crew count in **Build & craft → Craft → Repeat to stock target**. This policy is an optional independent-workshop feature; it never operates on the OriginAI-owned canonical founder world or the optional district workforce. No new recipes, materials, stock sources or automated citizen assignments are introduced.

At the end of each completed in-game day, after the existing production, construction, local source and water-service day obligations, the policy owner checks its bounded ordered list (maximum 24, one policy per station; stations making the same stock share one target). It permits at most one actual batch per rule per day. It compares currently owned stock and prospective outputs from already active jobs (not yet owned). It never starts another automatic batch when the target is already owned or existing incoming work could satisfy it. A batch is indivisible, so the final owned balance may exceed the target by one batch. Manual jobs remain available independently: this is not a hard inventory cap.

The existing construction/production owners exclusively create each actual job, check the recipe station, technology, era, manual workforce, utility, stock inputs and reservations, consume actual labor and game time, and settle output. No extra resources or time are invented. All recipe outputs are checked against the actual independent inventory ceiling before scheduling; if the capacity fills during an already-reserved job, the ordinary production owner retains its escrow in blocked-output status. These are the existing global independent inventory limits, not a new physical warehouse allocation or native settlement storage model. A policy can be blocked by missing inputs, occupied/condition-failed stations, insufficient available crew, actual utility requirements, or an exhausted stock/job/receipt ceiling.

When a target is reached, future scheduling waits; actual later depletion may restart the policy. Pause and stop affect only new attempts: they do not cancel a real job already possessing escrow. Cancelling an actual matching production job through the existing Craft button returns the actual reservation when the owner permits it and pauses that policy, preventing silent rescheduling. Resume is explicit. A repeat setup cannot overwrite a different recipe/output while a station rule exists. An added station must match the existing shared stock target; the player can adjust that target through any existing rule, changing only the target across those stations while preserving their individual crews and enabled states. Paused stations stay paused. Existing active job outputs are counted once, so automatic production stops when owned plus incoming can meet the shared target. The Needs desk displays the actual current owned balance and pending potential output, exact blocked/paused/ready status and a link to review the specific station/recipe. No stock is promised merely because a rule exists.

## Deterministic calendar and persistence

The bounded pass is processed in sorted station-ID order, charging one of the caller's work-budget units per rule. A partially processed pass blocks new user commands and the next game day until resumed. It persists its day and cursor; previously processed rows never run a second time in the same day. Configurations hold only station, recipe, output, target, workers, enabled flag and creation day; there is no second stock ledger or parallel simulation. Native integration and district activity do not consume these rules.

A world with at least one saved policy uses independent session schema 7 and a validated small `quotas` component, retaining the exact flora revision and existing optional cultivation component. Old schema 3–6 worlds migrate without any preconfigured rules. When all policies are stopped, the snapshot retains the old schema choice and contains no quota component. A future legacy reader must explicitly reject schema 7 rather than silently discard active policy state. The actual nested production and construction save format, existing job IDs and catalog compatibility remain unchanged. Restore rejects malformed rule IDs, mismatched stations, inaccessible recipes, unsupported worker counts, inconsistent shared targets, invalid cursor/calendar and quota data in pre-7 snapshots. Actual authoritative job receipts and operations are independently validated by the existing owners.

## Tests

The actual world test begins with no stock, gathers finite oak and riverbank materials, builds two stations, clicks the real Craft controls, and checks the Needs navigation. It verifies no immediate credit or reservation, two real station policies, interrupted one-unit-budget pass save/restore, equivalent continuation, pause/resume and exact cancellation escrow return, target reached with whole batches, no extra scheduling while satisfied, actual depletion and rescheduling, stop while an existing job finishes, legacy save shape, and source/stock conservation.

Separate explicitly synthetic capacity fixtures restore the actual completed world, fill an inventory byproduct to the existing stock ceiling and verify no extra reservation; a second fixture fills output stock after a job starts and verifies blocked escrow, absence of duplicate jobs and actual refund on explicit cancellation. Synthetic quantities are not provided by the ordinary game. The real game retains historical recipe, conservation and ownership semantics.

### Inventory Reserve Planning — researched second input floor

The independent tile-city's **Inventory Reserve Planning** research costs 2 RP
in the Copper Age and follows **Neolithic Industry**. This is a scheduling
method, not a new building, recipe, production rate or stock source. The
research is offered only where the real kiln/brick route exists.

Before research, every station retains its existing optional single-input
reserve. Once researched, the repeat-rule panel exposes a second, distinct
recipe ingredient and its own retained quantity. A kiln can, for example,
keep both clay and dry firewood: the existing 10-clay/2-firewood brick
batch may be started only when both separate remaining free-stock floors
are satisfied. Recipe selection remains explicit. Actual shared inventory,
ownership, repair state, station crew and ordinary paid production
requirements remain authoritative.

- A failing first or second floor blocks the automated attempt without
  creating a job or consuming either ingredient.
- The policy protects only new automated batches at that station. It cannot
  promise stock against unrelated manual crafting, household use,
  construction, trade or another station's consumption.
- The player may remove the second reserve without disturbing the ordinary
  one-input rule or an already-reserved job. Each station's two reserves
  remain separate even when their output target is shared.
- Saved dual-reserve rules use nested quota schema 3. The second setting's
  accepted game day must not precede its actual research purchase.
  Existing no-reserve/schema-1 and one-reserve/schema-2 rules retain their
  original shape; removing the final second reserve reverts to schema 2.
  The outer city snapshot remains compatible.

Developer proof from exact base c543724:
`game/tests/verify_dual_reserve_research.gd` passed 66/66 checks. The
full independent session advances through the appropriate era, purchases
the exact prerequisite and the two-point technology, constructs the real
kiln with named labor, sets both floors through the panel, denies each
insufficient-stock case, and credits precisely eight fired bricks from ten
owned clay plus two owned firewood through two actual named craftspeople.
Whole-session mid-policy and completed states roundtrip; forged second
ingredients, missing/late research, and a hidden second rule in an old
nested schema are rejected. The scenario uses explicitly labelled finite
QA input stock and earned-RP balance fixtures; it does not claim a
physical Android performance measurement.
