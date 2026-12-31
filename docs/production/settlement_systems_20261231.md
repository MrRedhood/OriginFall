# OriginFall settlement systems review · 31 December 2026

Starting revision `e671994`. The table identifies code inspected or located under `world_generation/game/scripts`. The last column tracks examples still needing implementation or verification. No row represents a complete feature group.

| Area | Existing implementation or test evidence | Open work |
|---|---|---|
| 1. Setup and terrain | Independent world and regional routes | Difficulty presets, per-tile bonuses and terrain edits |
| 2. Residents | Survival, thermal service, families, immigration and education | Equipment wear and dedicated reception facilities |
| 3. Labor | Careers, staffing reports and field crew limits | Nearest eligible replacement on death |
| 4. Wellbeing | Civic services, public safety, family stress | Governance and responses to serious crime |
| 5. Health | Hygiene, illness, sanitation and absence | Distinct illness rules and occupation risks |
| 6. Learning | Citizen education and settlement research | Verify school distance, production and supply dependencies |
| 7. Crops | Weather, seasons, rotation, automatic orders and crew scheduling | Soil bonuses by tile and fertilizer accounting |
| 8. Livestock | Managed pens, breeding targets, rations, keepers and production | Surplus processing and contagious herd events |
| 9. Wild resources | Natural gathering and resource bindings | Fishing overlap, pollination and forest competition |
| 10. Extraction | Surface worksites and raw water tanks | Exhaustion and mine upgrades |
| 11. Processing | Production catalog, kiln and metal stock | Audit all recipe inputs through final consumers |
| 12. Homes | Household registration, elder moves and interim housing | Dedicated nursing services and home inventories |
| 13. Logistics | Specialized storage, local haul and starter market | Weight limits and producer backpressure across routes |
| 14. Travel | Connected route construction, preview and commute matching | Bridge approaches, tunnels and cemetery capacity |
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

### Household allocation and birth capacity

Homes now have two limits. A bed accommodates one person. A family space accommodates a household with children or an expected birth. One-bed shelters have no family spaces. Homes with two or more beds have at least one space, increasing to two at eight beds and one more per four additional beds. This is a provisional balancing rule. Unrelated residents may still use spare beds.

The planner looks at up to 256 nearest operational homes in camp range. It considers larger households first and chooses the smallest suitable remaining space, resolving ties by distance and building ID. Children stay with their living mother or, when unavailable, their father where possible. The current partner joins the group when eligible. Residents without a fitting household can still shelter separately. Heat and cold priority still determines who receives shelter during a shortage. Living residents take priority over a reserved bed after housing loss.

A monthly family decision now checks that the proposed household fits, the other dependent groups fit, every resident has a bed and every expected birth can be accommodated. Food, water, health, consent and timing rules still apply. An existing pregnancy continues under the original survival rules. A change in housing does not cancel it.

### Registered homes and work assignments

At the end of each day the settlement records home IDs for living residents with beds, including newborns. Families prefer a home that accommodates them and keeps the most returning members. Other residents keep available places before newcomers fill vacancies. When that would split groups, the planner also tries a fresh allocation and takes it if more groups stay together. This greedy search can miss an arrangement. A closed home cannot provide shelter.

Family saves with registrations use schema 2. Loading verifies resident identity, dwelling type, construction progress and bed capacity. Older saves acquire registrations after the next completed day. Registered homes, current plans and observed locations may differ when a building closes or someone visits a workplace.

The ranked work scheduler can exchange two willing builders or two workshop workers at the same priority. It looks ahead at most 12 slots per worker and allows one exchange per person. Neither estimated trip cost may rise and the rounded combined saving must be positive. The home and station coordinates provide a direct walking estimate when no maintained route improves it.

The population regression exercises 30 residents in three longhouses, a first birth on day 366, migration, invalid registrations and crossed builder offers at equal and different priorities.

### Voluntary elder moves

The Bronze Age Courtyard Mudbrick House (BLD-000015) shares its eight beds with residents of all ages. After ordinary placement and expected births, each resident aged 60 or older has a seeded 60% monthly chance of volunteering for an open courtyard bed. The choice is stable within a month. Partners must both volunteer and fit together. Households with dependents or an expected birth stay out of this voluntary move. A move frees the old beds and uses the ordinary day-end residence registry. Closure triggers normal housing reassignment.

The population panel counts elders currently assigned to courtyard homes, including ordinary occupants. These are shared homes without dedicated nursing, staffing or medical bonuses. The family suite constructs the actual building and uses synthetic ages and relationships to test the move rules.

### Immigration decisions

Starting on simulation day 90, a new group of eight adults requests settlement every 365 days. The decision stays open for 30 days including the opening day. The journal directs players to Workers → Staffing. The panel displays the deadline, bed demand and current ration stocks. Declining closes the current wave. Ignoring it until expiry has no population effect.

Welcome checks current shelter capacity, household placement, expected children, lifetime and living population limits, and 14 daily food and water rations per person after admission. This reserve is a threshold, so accepting spends no stock. Recheck the reserve after subsequent trades. New residents join the household register immediately and start consuming rations and taking shifts the following day. The settlement can receive travelers without a dock or a dedicated immigration building.

Family schema 3 stores the accepted days and latest refused wave. The loader reconstructs individual names, ages, sexes and lifespans from the world seed and wave. Earlier family saves remain readable. Region totals include arrivals separately from births. The population test covers a live 30-to-38 transition, a reserved-water shortage, expiry, decline, daily consumption and save replay. The mobile panel test uses a controlled offer to exercise both touch choices.

### Cold-weather admission

The staffing panel estimates fuel for the next 14 days using the camp’s daily temperatures. Days below 18°C count as heating days. If the forecast reaches 0°C or colder, welcoming a group requires hearth coverage for occupied beds and reserved births, plus enough available dry firewood. A shortage during a milder forecast produces an advisory. Declining remains available.

The planner uses the same resident IDs and household rules as admission. It allocates each operational communal hearth to nearby homes in settlement order, up to 15 people within 12 m. Nearby homes share the same service capacity. Each used hearth costs one unit per heating day. Opening or accepting an offer spends no fuel. The daily simulation still charges actual service based on local temperatures, clothing and citizen locations. The estimate assumes people stay home and existing hearths remain operational. It does not guarantee protection from extreme cold.

The winter regression uses nine paid roundhouses and three hearths. After all three hearths open, a forecast of 14 cold days requires 42 units. Reserving one unit elsewhere blocks admission. Releasing it permits the group to enter, and the first daily receipt uses three units.

### Interim housing

All ten Neolithic portable residences (BLD-001341 through BLD-001350) serve as interim housing while erected, operational and in range. Each retains its original capacity of three to eight people, materials, research and relocation rules. Packing and moving a shelter removes it from the available pool. Ordinary fixed homes, including the early hide tent, keep their existing roles.

The planner first fits existing dependent households. It prefers a permanent room that can take everyone, including expected children. Existing families may use temporary rooms when displaced. A proposed pregnancy requires a permanent room and cannot take priority over existing dependent groups. Remaining residents keep permanent addresses where possible. Registered boarders have first claim on permanent vacancies before newcomers. The planner then fills temporary beds. Day-end registration and the normal save format persist each change.

Workers → Staffing distinguishes the number of arriving adults who would need interim shelter from occupied and reserved interim beds. The map and citizen profile identify temporary addresses. The population regression builds two longhouses and two portable residences, welcomes eight adults, restores that state and then adds a third longhouse. All 38 residents have permanent addresses after the expansion and reload.

### Road-aware work assignments

Builders and workshop workers can trade otherwise equivalent offers when maintained roads or gravel paths reduce estimated walking time. The game uses provisional walking speeds of 1.25× on footpaths and 1.5× on dirt roads. The selected citizen panel reports the estimated route distance and time saving against a direct walk. Actual character motion, freight, wages and work output are unchanged.

Each matching pass builds a temporary graph from operational route tiles and relevant endpoints. Two rectangles must share an edge of positive length. Each crossing lies at the midpoint of that edge. Walking from a building center to the edge costs normal walking time. Inside each route segment, A* uses the straight crossing distance weighted by the surface. Separate entry and exit points prevent cutting through another building. Repairs and closures take effect on the next query. Untiled sites use direct distance. The direct estimate ignores barriers, and the calculation assumes level terrain.

The planning test builds two 100 m roads with 8 m path extensions. Each worker can choose a 111 m connected route over an 84 m direct walk. Taking one path out of service prevents the exchange. The fixture also checks unfinished roads, corner contact, disconnected segments, resident inspection and unchanged inventory.
