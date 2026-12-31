# Maintained-route work commute pressure — 2026-12-31

OriginFall's actual named builder and production-craftsman offers now feed the existing connected pedestrian road/footpath graph before matching worksite commutes. One bounded, deterministic free-flow pass counts each offered resident once on each traversed maintained physical segment, only where connected route travel beats direct travel. No trip is inferred from population, building capacity, a path icon, or an unfilled requested job.

The model deliberately estimates a single commute pulse rather than claiming measured traffic or simulating vehicles. Each maintained segment has an abstract pulse capacity of eight offers per actual metre of tile width, scaled by current building condition. A segment at or below its capacity retains the existing 1.5× road or 1.25× footpath walking speed. Over-capacity use raises traversal cost by 0.5 × overload ratio above capacity, bounded to 2× the original traversal cost. The graph may choose another connected route or fall back to the direct-travel estimate. The load snapshot stays fixed during this matching pass, so assignment order cannot create fictitious feedback or infinite rerouting.

Existing work matching still exchanges only already accepted offers within the same profession and work priority and rejects a swap that makes either estimated commute longer. Routes under repair, unfinished segments, isolated segments and corner-only contacts retain their existing restrictions. No actual vehicle movement, freight capacity, commute completion, accident, emissions or walking animation changes are claimed. Offers are not proof of completed work; the existing career and stock owners remain unchanged.

The per-workday demand includes at most 256 distinct named offers; each contributes at most once per physical route ID. Invalid duplicate and excessive offers are rejected without changing the previous demand snapshot. Cached route results are limited to 1,024 pairs, and the graph is constructed only when a same-role/priority matching group has more than one candidate. No persistent save fields or extra resource ledgers are added.

## Verification

Godot 4.8 isolated actual-session QA uses existing constructed road and path segments:
- 12 named QA offers across both real route segments preserve free-flow cost.
- 100 named QA offers saturate the existing 100 m dirt road and short footpath; the estimated multiplier is finite, exactly 2×, and direct travel becomes preferable.
- The existing actual matching owner leaves a previously crossed commute assignment in place when routing both assignments onto the congested corridor would worsen their estimates.
- Reversing demand order gives identical results; duplicate identities and 257 offers are rejected atomically; clearing demand returns free-flow cost. Construction and material stock snapshots remain unchanged.
- Actual same-role career ranking and worker/stock conservation regressions remain intact.

No asset, archive, economy, research, OriginAI or save schema changes. No Android or physical-phone traffic throughput measurements.

Local verification: final focused commute fixture `CITY_TRAFFIC_FOCUS_QA checks=55 failures=0`; complete planning suite `CITY_BLUEPRINT_PLANNING_QA checks=1199 failures=0`; career suite `CITY_CAREERS_QA checks=942 failures=0`. The complete suites ran before the final minor deterministic graph ordering and empty-matching optimization; the focused test passed after both changes.
