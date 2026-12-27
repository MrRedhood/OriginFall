# Priority asset production run — 27 December 2026

**Verified result: 948 new unique primary assets, bringing the private-main completed register from 2,483 to 3,431.** The 500–1,000 target for a single sustained production run was achieved without inventing filler or counting duplicated LODs, animations, variants or old meshes. The exact inspected asset baseline is `6660d83358b616c1e71d33b311836890ffcc5362`.

| New family | Verified unique primary visuals |
|---|---:|
| Building/site/farm exterior and HLOD plots | 204 |
| Real/fictional machinery, utility, medical and tool art | 147 |
| Prepared food visuals | 296 |
| Wearables and material/component primaries | 93 |
| Minerals, planting stock, fibres, ecology and raw materials | 116 |
| Animals and birds including prior alligator | 61 |
| Transport and civilian support equipment/vehicles | 26 |
| Terrain | 5 |
| **TOTAL** | **948** |

The 300 named prepared foods resolve to 296 distinct primary visuals plus four shared visual aliases. 177 checked non-counted visual mappings were recorded during this run, including two actual material variants (silk saree and suede sheet). Existing geometry reuse, exact canonical IDs and pending game integrations are documented. The previously underway American alligator was completed with its source, mobile/HQ geometry, rig, 15 clips and documented close-up limitations; no new assets were selected from the old queues.

## Verification and Android limitations

- The final completed register was parsed: 3,431 checked primary rows and 3,431 distinct IDs; all 948 newly registered IDs absent from the starting 2,483 IDs.
- Exact active-queue audit against its original named rows: zero unaccounted removed numbered rows. Pending items only moved with actual checked visual evidence or component/variant mapping. An earlier material-column match error was audited and repaired before subsequent production.
- Editable Blender sources, optimized runtime GLBs, stable individually selectable nodes, appropriate map icon/atlas, actual contact-sheet review, zero-degenerate geometry checks and actual Godot imports preserved in each batch's evidence. Source masters are not runtime meshes. Detailed animals use optional close/HQ tiers and bounded mobile LODs, with actual rig/animation checks documented per pack. Some small city-view animal art is stylized rather than photorealistic close-up.
- [Cumulative 3,001-asset review](priority_cumulative_asset_audit_3001.md) reviewed every then-new model's LOD budgets and flagged 28 heavier far meshes for visual-icon/HLOD substitution. Catalog triangle counts are not simultaneous scene budgets. Use one runtime tier per entity and stream by region/importance. Physical 3 GB Android FPS/PSS remain unverified until integration and representative tests; no gameplay or APK creation was authorized in this run.

## Scope that remains

Exactly one explicitly named active queue item remains pending: **Gravemica cavern extraction chamber**. The owner supplied an exterior-only art rule; an actual cavern interior needs the owner to resolve cave visibility/permission. A generic external cave mount is not a completed interior chamber. The old broad terrain/cave/clothing/tool category allocations are planning targets rather than individually approved named designs. They are not claimed completed. Do not manufacture filler to reach 1,000; await specific approved named priority additions or a clear mandate to enumerate useful remaining designs.

[New priority queue](../../New%20OriginFall%20assets.md) · [Completed register](../../completed%20assets.md) · [Final reuse record](priority_final_reuse_20261227.md).


## Follow-up — final exterior cave asset

The owner clarified that even natural caves must be exterior-only, because players see only the outside. The previous Gravemica cavern extraction chamber request has therefore been converted to an exterior entrance and exposed mineral formation (PRS-000117), with an opaque dark mouth and no interior meshes. The Blender source and three exact Godot-imported exterior LODs (1,907 / 783 / 267 triangles) passed unique geometry and zero-degeneracy checks, with visual inspection. The new total is **3,432** unique checked primaries, **949** created in the sustained run; the previous 948 milestone remains its historical snapshot. All individually named priority entries are reconciled. See [Gravemica exterior art](priority_gravemica_cave_exterior.md). Unnamed category allocations and actual game integration remain future work.

