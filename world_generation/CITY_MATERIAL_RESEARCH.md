# Material efficiency research and prerequisite budgeting

This changes the independent city-builder's actual construction material policy,
not the visual catalogue or the availability of reference-only buildings.

| Research family | Minimum era | RP | Prior family | Material saving on new plans |
|---|---|---:|---|---:|
| Material Efficiency | Copper Age | 2 | none | 5% |
| Advanced Material Efficiency | Industrial | 5 | Material Efficiency | 10% |
| Precision Prefabrication | Modern | 5 | Advanced Material Efficiency | 15% |
| Modular Fabrication | Space Age | 5 | Precision Prefabrication | 20% |

The last two are new balance choices, not claimed historical requirements. The
strongest purchased tier applies (no stacking). Each stage uses
`max(1, ceil(base_units * (100 - saving_pct) / 100))` per existing required
material. Costs remain whole units; construction still needs its original
labor, existing research/age gates, location, and actual available stock.
Already-accepted sites retain the exact research and material bill captured at
placement. Salvage still derives from the materials actually consumed and
retains its existing maximum 50%; no currency is created or charged.

The research panel now computes the total remaining RP budget for the
selected family's missing prerequisite chain, current-balance shortfall,
highest still-required era and earliest eight steps in purchase order.
Longer paths disclose exactly how many additional steps are not shown. A
paid predecessor ends the traversal; this preserves valid historical saves
where a predecessor was not required under the old policy. This projection
does not purchase a family, predict time or bulk-unlock anything. Existing
exact prerequisite navigation and one-family physical confirmation remain
unchanged. Missing/cyclic catalogs cannot expose an invented path. The progress
summary and branch filters now distinguish playable research from reference-only
families, so unimplemented designs do not count as required research completion.

The research clock remains one pool with existing school rates, strongest
3/10/20% institute speed boost and unaided 250-year rate. Existing saved
purchase prices and current old family IDs, prices and prerequisites are
unchanged; only the added families are new, with no legacy purchase price.

The catalog supports bounded query/pagination capacity of 20,000 nodes and
500 branches. This is not a claim of implementing 20,000 technologies.
The construction command still explicitly caps accepted technology arrays at
256 entries; safely supporting more bought technologies requires a separate
versioned entitlement/save representation, migration and memory/Android
verification rather than simply raising that guard.

## Bounded research-query scaling

Exact `id:` navigation is a direct lookup rather than a complete catalog
scan. General category and branch queries read the smallest available
sorted index and then verify the remaining intersection. Category and
branch directories are sorted once with the catalog, not each HUD refresh.

A path budget still stops at the nearest actually paid predecessor. The
single-result query walks its chain once; multi-row queries share a
temporary sparse prefix memo at every 32nd ancestor and each requested
family. Only the first eight IDs are materialized for each row. No path memo
survives a query, owner restore or purchase; all state and entitlement
rules remain unchanged.

The host-only `verify_research_query_scale.gd` regression constructs a
synthetic graph of 20,000 ordered families in 500 branches, including the
worst-case 20,000-node prerequisite path and a 200-row deep page. It checks
exact affordability/status counts, branch/category intersections, stable
pagination, exact-ID behavior, stale-cache prevention across changed
ownership, and nonuniform forked prerequisites. The synthetic graph is
never a playable catalog and is not saved or attached to a city.

One measured Godot 4.8 host comparison ran the same regression against the
first material-research change and the indexed projection:

| Synthetic query | Before | After |
|---|---:|---:|
| Deep 200-row page | 25,663.904 ms | 538.616 ms |
| Exact deepest family | 185.540 ms | 215.099 ms |
| Filtered 15-result branch page | 932.630 ms | 245.904 ms |
| Static allocator peak | 157,480,510 bytes | 156,897,208 bytes |

The deep-page improvement was about 47.6× and the branch-page improvement
3.8× in this run. Exact lookup avoids scanning the result directory, but
the extreme chain still takes O(depth) work and no reproducible exact-ID
latency improvement is claimed under concurrent host load. Both executions
passed 417 checks with identical normalized query digest
`72bb288f58c7ff4524639e08f23a0ce3a5e9016171fc62a1bff6131c4f0aafd8`.
The static indexes add approximately 627 KB to this synthetic 20,000-node
fixture before a query, but the sparse path memo reduced transient peak
above that baseline in this run. These are host timings and allocator
measurements, not Android FPS, PSS or hardware certification.
