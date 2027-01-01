# OriginFall — Astra 6.3 NEW future development queue
**Assigned by Aman:** 2027-01-01 23:08 IST. All prior tasks are retired from this active queue, not erased from history. Previous list is preserved in [archive](docs/production/agent_task_archive/Astra6.3_pre_20270101_2308.md). Continue recording every completed implementation, scope, evidence and blocker in [Astra6.3-handover.md](Astra6.3-handover.md).

## Strict 6 AM release isolation
Aman needs a stable playable universal **direct APK** at 06:00 IST January 2. Dot owns its entire live source, test, package and integration. The already delivered 23:05 test used gameplay SHA 502ae8fa; the morning revision will be selected and verified by Dot. Do not change the morning build or race Dot's work. These are new, future-only assignments, each a standalone prototype or reproducible analysis, not an assertion of live gameplay. Work on main only, and commit only in `future_work/astra/` plus your append-only handover. Use your own cloud computer/isolated project for Godot, Android SDK, local bench or Rust/C++ tests; do not run repository Actions, change workflow triggers, assets, canonical data, production schema, runtime source, release or APK. No writes to Antigravity's folder. Never copy whole production projects or large binary bundles into Git. Use small reproducible fixtures and scripts; report exact baseline SHA. Dot will integrate after the 06:00 APK is archived, task by task, on a later tested milestone.

## New queue (all initially pending)
### A — scalable simulation, navigation and town management
- [ ] AS-F01 Design and prototype a bounded identity/household store: 1k/10k/100k live citizens, individually named nearby, aggregate off-screen without losing lifetime death records. Benchmark time, memory and deterministic replay; no cap increase alone.
- [ ] AS-F02 Make a standalone deterministic household life course stress test with age 6 schooling, prior education prerequisites, legal adult family formation age 18+, maximum education age 30, dropout and retirement. Keep citizen histories and age cohorts.
- [ ] AS-F03 Develop job eligibility and labor replacement model: different skill tiers, apprentice progression, vacancy ranking, closest eligible worker and safe reassignment. Verify worker scarcity makes work slower, not duplicated.
- [ ] AS-F04 Prototype a route graph with road grades, congestion, pedestrian/vehicle mode, bridges/tunnels and reroute costs. Benchmark bounded route queries and invalidated routes on construction changes.
- [ ] AS-F05 Design and test emergency service dispatch (ambulance/fire/maintenance) using predictive availability and finite vehicles, fuel and staffing. Abstract accidents and rescue only; preserve actual trip/receipt identity.
- [ ] AS-F06 Prototype road intersections, queueing, transit routes and stations, limited active vehicles and off-window traffic summaries. Measure p95 routing time at dense settlements.
- [ ] AS-F07 Prototype researched optional zoning, residential/commercial/industrial/office and mixed density. Require real land, capacity, materials, roads, labor and finite demand; no automatic free building.
- [ ] AS-F08 Prototype district policies, service and congestion heatmaps, land value/rent-like pressure in later eras, no tax or building-fee regression. Make thresholds observable and editable.
- [ ] AS-F09 Develop construction scheduling and phased upgrading with identity-preserving redevelopment, finite salvage and worker competition. Test occupied home transitions and failed upgrades.
- [ ] AS-F10 Build a sandbox for district blueprint copy/rotate/placement with exact costs, collision/footprint and research gate proofs and undo validation; no instant construction.
### B — utility networks, environmental and citizen services
- [ ] AS-F11 Prototype power graph scaling and local generation/storage/transformer loads, outages and restoration from paid equipment. Model only genuine capacity, energy and receipt conservation.
- [ ] AS-F12 Prototype clean water/sewer graph at city scale with pressure/capacity, upstream contamination, reservoirs, treatment inputs/outputs, finite service reach and outage behavior.
- [ ] AS-F13 Design separate heating and cooling utility graph/coverage with weather, finite fuel/electricity, fuel preference, building insulation and household comfort. Test cold/hot extremes.
- [ ] AS-F14 Prototype finite household waste, actual consumption-derived waste and collection/recycling/disposal routes; explicitly balance all custody and conversion loss.
- [ ] AS-F15 Model sanitation and disease contact simulation with rates calibrated by crowd density, potable water and treatment capacity; deterministic event and recovery provenance.
- [ ] AS-F16 Prototype injury/health response with actual job exposure, finite medical supplies, triage and recovery. Reject unsupported hazard claims.
- [ ] AS-F17 Design fire, flood, frost and severe weather event chains with early warnings, paid services, evacuation, finite repair material and saved event receipts. No fake automatic rescue.
- [ ] AS-F18 Prototype eldercare, cemetery/cremation, homeless refuge and grief effects with actual citizen identities and finite slots; preserve no-animal death registry rule.
- [ ] AS-F19 Prototype education and research progression at game speeds using once-per-tier combined schools, 250/35/15-year earning and capped 3–20% institute boosts. Audit serial/branch dependency and migration.
### C — later-era commerce, logistics and systems
- [ ] AS-F20 Build an off-window supply/demand and logistics simulation that persists bounded coarse math deltas at 1,500×1,500 km. Active window 12×12 km, no off-window 3D or per-citizen agents.
- [ ] AS-F21 Prototype multi-stop caravan/ship/rail/road cargo routes with actual origin/destination stocks, cost, spoilage, transit time, finite throughput and cargo ownership. OriginCoin is trade-only.
- [ ] AS-F22 Model trade demand, price volatility, contracts and reusable merchant orders with finite inventories. Reject duplications, free coin, taxes and automatic gifts.
- [ ] AS-F23 Prototype warehouse/market distribution, goods filters, spoilage/cold-chain power, reserve protection and hauling priorities. Quantify throughput vs road congestion.
- [ ] AS-F24 Prototype functioning factories and later-era machinery with material bills, trained staff, energy, maintenance, bounded buffers and exact product output; no unrelated recipe substitution.
- [ ] AS-F25 Model economic enterprises, household needs and wages only where logically compatible with trade-only OriginCoin; no taxes, compulsory building purchase, or currency creation.
- [ ] AS-F26 Prototype service coverage and citizen wellbeing (health, safety, leisure, environment) and realistic citywide feedback. Use abstract crime events, not operational real-world criminal guidance.
### D — testing, native interoperability, performance
- [ ] AS-F27 Develop a deterministic long-run 1×/8×/30×/120× scenario corpus; save/reopen, clock, historical migrations and receipt conservation under thousands of completed jobs.
- [ ] AS-F28 Produce a test-only rendering benchmark for 12 km sliding window, 128 m batching, citizen LOD and bounded visibility. Track p95/p99 frame time, draw calls, triangles, allocation, and stage/eviction.
- [ ] AS-F29 Build standalone Android read-only device telemetry/diagnostic harness for API24+, ABI, GLES3, PSS, thermal states and low-memory recovery. Clearly separate emulator from physical device measurements.
- [ ] AS-F30 Investigate genuine pinned OriginAI native x86 interoperability in its own test harness; do not claim a target supported unless upstream code, NDK toolchain and exact ABI smoke all pass. Standalone player remains four-ABI.
- [ ] AS-F31 Prototype incremental save journal/compaction, checksums, corruption quarantine and forward/back migration while preserving exact ownership and historical event records.
- [ ] AS-F32 Create a mobile interaction accessibility test scenario for tiny screens, safe areas, 48px touch controls, compact HUD, 5m camera and named follow; no gameplay UI modifications before later integration.

## Handover and acceptance
For every task, append ID, baseline commit, changed path, description, actual runnable test command, exact outputs and failure count, limits, dependencies, and next action to Astra6.3-handover.md. Mark ✅ for a verified isolated deliverable only, with status **future prototype — not integrated**; do not claim it is in tomorrow's APK. Where unable to test, mark BLOCKED and state exact dependency. Preserve all prior handover entries. Do not reset other files or modify the archived old queue.
