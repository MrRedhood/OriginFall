# Bounded parallel wilderness collection

Baseline `9472efce1a22c5bee10be250eb228207fc0b7312` with the existing Phase 4 crisis session integration. The independent workshop now accepts up to eight separate, nonoverlapping rectangular resource search orders (wood, stone, seeds, crops or herbs), retaining the original `area_order` six-field head. Existing single animal discovery/escort remains exclusive and uses the original staged capture/delivery authority. No new resources, species, terrain counts, stock authority or NPC identities.

The existing eligible idle adult roster is filtered against actual work already assigned during that day. Distinct worker groups share due orders, in fair deterministic daily rotation. With only one order, the prior all-idle grouping remains available. With only one worker, at most one accessible cell is visited; extra workers at a visited cell affect only the existing bounded source yield. At most 64 accessible cells can be visited per day across at most eight 36-cell orders; raw terrain checks are bounded by 288. No inaccessible cell produces stock. The checked-cell prefix persists, so a partial search resumes later rather than silently granting all cells' resources or repeating an already checked cell. The previous one-worker path could still query all selected cells; this is corrected.

Actual stock still comes only through `loose.quote/gather`, with monotonically issued source receipts and existing conservation checks. The current calendar-day worker proof includes unique adults and receipt interval. A same-day retry reuses those actual worker slots without another gather; later livestock allocation excludes these workers. Save validation rejects overlapping pending rectangles, invalid progress, malformed or duplicate worker proof, overlapping known duty/keeper allocations, and missing proof key in a new partial/queued save. Old single-head saves still restore without additional fields; `area_queue`, `area_progress` and `area_shift` are additive, normalized and validated. Last visual walk/report remains transient, not a new saved economy owner.

The existing cultivation panel shows pending count, head checked-cell progress, actual last-shift results and an explicit cancel-pending button. Cancel clears only unsurveyed pending orders; all actual prior receipts survive. Terrain preview cancellation remains independent and read-only even when an owner is pending or the queue is full. No new manual worker assignment authority, no new salary claim; work uses actual eligible named residents.

## Verification

Actual seeded V2 full session (30 survivors, no fabricated resource credits): three distinct rectangles containing 36 wood cells, 36 stone cells and 4 herb cells. Day 1: 28 distinct actual idle workers, all three tasks, 46 accepted finite source receipts. Two large orders preserved partial cursor; small order finished. All 76 cells checked and all three orders completed by day 3, with 152 unique source receipts, 84 worker-shifts and conserved stock. Exact full-session partial-save/replay hash: `6d15eab4553d07501ceebec8397414c9da5c6a9a95bea01dd7e0b9eacdf5f1ac`.

The same suite tests exact old single-head save, actual no-worker delay, isolated one-worker and next-day fair-rotation probes (discarded by restoring untouched checkpoint before real simulation), overlapping/cap rejection, actual mobile cancel signal, partial save/load, corruption rejection, same-day idempotence and full replay.

| Host Godot 4.8 regression | Assertions passed |
|---|---:|
| `verify_city_area_queue` | 281/281 |
| `verify_wild_seed_search` | 3091/3091 |
| `verify_city_crisis_session` | 14/14 |
| `verify_city_hygiene_session` | 11/11 |
| `verify_city_communal_leisure_session` | 28/28 |
| `verify_livestock_economy` | 182/182 |

| `verify_virtual_game_entry` | 188/188 |
| Distinct local assertions | 3795/3795 |

Actual host imported V2 project; not a physical 3 GB Android RAM, FPS or thermal certification. Current collection remains a bounded abstract local shift, not a new long-distance logistics or free-roaming AI simulation. Multiple simultaneous animal escorts remain future work; an active capture is not silently canceled by the resource queue.
