# Antigravity follow-up acceptance — 1 January

Scope: every incoming commit after the prior 08:00 overview, separately identified by exact SHA. Review the code and execute the standalone tests; do not confuse Python design-owner tests with live Godot ownership. All source assets and historical game saves stay preserved.

| Commit | Proposal | Standalone checks | Runtime boundary |
|---|---|---:|---|
| `722f1bbed21ee6ba418de8af93afa0b5d608885c` | AG-W04 fishery v2 | 4/4 | Prior probe replay rejects invalid coordinates, historical receipt/worker/regen edits and overlapping claims. Actual species, canonical water body, named workers and owned processing equipment still required. Detailed separate recipe-owner review underway. |
| `4b73d52e948816ed28e5461e3d9d415341ccf771` | AG-W06 crop pest v2 | 3/3 | New bounded neighbor/worker checks useful; cannot replace one real farm ledger. |
| `010661bdd65beb764fdb3eb70d535eb2a89fabe1` | AG-W07 orchard v2 | 3/3 | Atomic sapling validation improved; preserve 18 real existing orchard species and real stock. |
| `875ad695af01a4d803244ad9f8c6f72670c5e19a` | AG-W09 local terrain v2 | 3/3 | Cut/fill signs, locality and soil ledger bounded; still no live terrain/geometry/stock/paid work authority. |
| `d9068d3ca32f0d503137fdbe1240514be68aeb99` | AG-M01 pack validator v2 | 2/2 | Strict schema/version/container improvements, but no asset receipt/hash/path existence verification or runtime gameplay entitlement. Retain stronger compiled reference-pack policy. |
| `0c75f42f106649af8e47381a431c6dbc5ea8c950` | AG-W01 weather/terrain scenario math | 3/3 | Adapt climate modifiers into existing canonical virtual weather, not Python execution or an alternate terrain owner. Existing world geography and weather preserved for Temperate. Terrain bias still blocked. |
| `37f1ebaf8203d2ed1477e7c46011e410d453cb2c` | AG-W02 natural scenarios | 2/2 | Five data-only descriptors; real terrain bias and biome/site/water validation absent. No scenario objectives or new 1,000 km world. |

**Independent adversarial probes (reproducible via `python docs/production/tools/probe_antigravity_v2_reviews.py`):** The fixes are genuine improvements to the standalone models, but further real game acceptance must not bypass live owners. The following valid-interface cases remain.

- W06: harvest 10 units, rehash the plot with cleared=false/growth=100, second legitimate worker harvests an additional 10 from the same plot/day. A shared production ledger and semantic cycle replay remain necessary. No claimed pest mitigation or harvest effect yet.
- W07: 10 single-day disease steps kill at age5; one ten-day batch gives age10 for the same dead tree. A rehashed day-zero tree marked mature earns 12 fruit without actual years. Binding planted-day/age/disease to exact weather is still required.
- W09: after a draft undo, dropping retired op IDs and rehashing allows reuse of the same operation and credits another 1000mm nominal soil. It has no terrain world descriptor validation against the live game, no material/labor/occupancy authorization, no physical hydrology. Keep source and proposed terrain math separate.
- M01: a syntactically allowed but nonexistent `assets/nothing_here.glb` reference passes. Keep existing content SHA/namespace reference-package checks; no new asset activation.
- W01: at a 10km region border two points 2mm apart with equal base elevation and balanced profile return heights 298.54 and 293.20 (5.34m step). Default standalone climate changes given 15°C/5mm to 5.9°C/4.965mm, double-applying preexisting seasonal behavior if bolted on. Do not modify terrain using this discontinuous math; adapt only meaningful optional weather multipliers on the existing continuous seeded local authority, with default historical values unchanged.
- W02: unmapped arbitrary preferred biome and harsh/mountain legacy 1,000km scenario both accepted. Independent validator audit also found missing/wrong task/scope, seed out of signed 64-bit domain, control/bidi text, 60° slope and malformed profile list TypeError. The actual founding site caps slope at 12°, checks shoreline and uses native numeric profile IDs. Keep all proposed descriptors reference-only until a genuine fixed-seed camp/biome/freshwater proof and canonical terrain scenario exist.

Counts here cover standalone proposal checks only; no free fish, trees, crop goods, land alteration or mod content has been added. AG-W01 actual game implementation/verification is separately recorded in the climate scenario receipt.

### Independent W04 v2 follow-up

All four supplied positive tests passed, and the original eight invalid-interface probes were rejected. New valid-interface probes by the exact-source review found that a caller-created river could hold Atlantic cod with an arbitrary "banana" gear ID and report external connectivity; rehashed impossible full restock and absent/forged gear receipts, trade-connectivity flag, oversized regen carry, erased receipt/worker proof and impossible same-day stock_after were admitted. Thus neither finite species catch, hatcheries nor maritime access is promoted by this module. The live game's actual boar and exposed flint additions are distinct owner-backed material routes, not fisheries.

### Climate scenario integration

Three selectable weather profiles now use the game's one authoritative seeded weather stream. The actual 640×320 new-game menu and physical touch target, real selected Harsh-world camp, 1,500km world/12km window, environment-bound checked save and wrong/missing/forged profile rejection passed 1,041/1,041 developer-stage assertions. Within 252 sampled coordinate/day pairs, harsh had 157 freezes vs mild130; 144 winter observations colder and 151 rain observations wetter in mild. Shared render snapshot uses the identical profile and same base terrain, rivers, physical geography and calendar. Default Temperate stays at identical historical environment hash; explicit nondefault scenario writes a tightly validated descriptor and environment hash. Terrain bias remains pending. This is not phone performance testing.

### AG-W02 partial follow-up — genuine suggested riverbank starts

Instead of deploying unverified terrain-bias descriptors or claiming arbitrary biomes, three deterministic suggested seed/actual climate pairs now select legal camp points on the existing map. Actual local scan and revalidation under the weather profiles measured:
- Mild seed 20270101: (625000,405040) m, actual fresh water distance59.691m, Alluvial river valleys, elevation317.978m.
- Temperate seed20270102: (55060,1304980) m, actual fresh water distance59.234m, same real landform, elevation121.597m.
- Harsh seed20270103: (585060,615160) m, actual fresh water distance59.797m, same real landform, elevation511.376m.

Verified actual exact 1500km descriptors, 640×320 menu and physical touch targets, normal legal dry site/shoreline validation repeated, actual scene starts at recommended camp, wrong seed/climate and supported historic 1000km world are not overridden, no citizens or free stock before confirmation; actual normal 30 survivors and ordinary stock after. Godot developer-stage 25/25, with legacy test corrected to historical flora8. The player may relocate anywhere legal; no terrain modifications, objectives, or forced special supply. The exact five Antigravity descriptors are still reference-only as such; this safely adapts only their meaningful seed/climate suggestion concept into the game.
