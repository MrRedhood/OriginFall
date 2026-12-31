# OriginFall settlement systems review · 31 December 2026

Starting revision `e671994`. The table identifies code inspected or located under `world_generation/game/scripts`. The last column tracks examples still needing implementation or verification. No row represents a complete feature group.

| Area | Existing implementation or test evidence | Open work |
|---|---|---|
| 1. Setup and terrain | Independent world and regional routes | Difficulty presets, per-tile bonuses and terrain edits |
| 2. Residents | Survival, thermal service, families and education | Equipment wear and immigration |
| 3. Labor | Careers, staffing reports and field crew limits | Nearest eligible replacement on death |
| 4. Wellbeing | Civic services, public safety, family stress | Governance and responses to serious crime |
| 5. Health | Hygiene, illness, sanitation and absence | Distinct illness rules and occupation risks |
| 6. Learning | Citizen education and settlement research | Verify school distance, production and supply dependencies |
| 7. Crops | Weather, seasons, rotation, automatic orders and crew scheduling | Soil bonuses by tile and fertilizer accounting |
| 8. Livestock | Managed pens, breeding targets, rations, keepers and production | Surplus processing and contagious herd events |
| 9. Wild resources | Natural gathering and resource bindings | Fishing overlap, pollination and forest competition |
| 10. Extraction | Surface worksites and raw water tanks | Exhaustion and mine upgrades |
| 11. Processing | Production catalog, kiln and metal stock | Audit all recipe inputs through final consumers |
| 12. Homes | Housing expansion and population capacity | Separate household slots and voluntary elder moves |
| 13. Logistics | Specialized storage, local haul and starter market | Weight limits and producer backpressure across routes |
| 14. Travel | Connected pedestrian route preview and construction | Bridge approaches, tunnels and cemetery capacity |
| 15. Trade | Regional routes and finite material trade | Partner reputation and shipping schedules |
| 16. Events | Weather damages crops and interrupts harvest | Settlement warnings, response policies and area damage |
| 17. Defense | No combat verification in this pass | Optional raids and squads remain deferred |
| 18. Visitors | No tourism verification in this pass | Visitor demand, attractions and income |
| 19. Integration | Session tests for planting and harvest, survival and population reports | Multi-year shortages, recovery and device measurements |

## Changes and limits

The route test executes 50 assertions and CI now expects 50. Previous run 52901571512 recorded 381 independent passes and one stale marker.

Ordered harvests take priority over sowing. The earliest closing window wins, with stable cycle IDs for ties. Automatic orders issued during processing begin the following day. Older interrupted saves retain their original queue for that day. The clear-weather estimate uses remaining tiles, 100 tiles per worker-day and at most eight workers per field. It does not reserve workers or storage.

At monthly reviews, eligible couples can postpone a new pregnancy. The seeded percentage adds up to 20 points for population above 30, 25 for housing occupancy above 85%, 35 for average wellbeing below 75 and 20 for illness prevalence. These are provisional game-balance values. Existing pregnancies keep the original survival rules. The population panel shows current conditions.

Local Godot 4.8 headless checks passed for routes, crop farms, automatic harvest and sowing, both crop sessions, rotation, crop weather, families, survival, population planning and the staffing panel. No physical Android performance measurement.

### Field warnings

The town journal checks open harvests at completed day boundaries. It warns seven days before expiry or earlier for large plots that need more days at full staffing, then again before the last work day. A shorter window can combine warnings. If a time jump crosses both alerts the journal shows the latest actionable one. The simulation still requires an order, workers, suitable weather and room in stock.

The real-field regression now follows an idle crop through expiry and checks both reminders, save recovery without repeated warnings, and conservation. Harvest window offsets use the repeating 365-day calendar and season mask. The cache is derived and stays out of save files.
