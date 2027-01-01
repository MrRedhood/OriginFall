# Astra integration candidates

Base 29107a0c28d40568a531dec612be5241e8552573. Run `bash astra/verification/combined.sh` from a clean coding source checkout with Godot 4.8.stable.official.6b1d9928d and Git access to the priority utility GLB. The script copies the project to temporary storage, installs the test modules, applies each diff in dependency order and uses fresh profiles. The original utilities/utility.patch is historical and already superseded on main. Do not reapply it.

| Candidate | Scope and limits |
|---|---|
| districts | Parcel groups, paid growth, density survey and pedestrian queues. The proposed six-minute assembly limit supersedes the earlier trial. No motor traffic. |
| people | Resident profiles, local service access, household planning, pantry and equipment trials. Standalone stock and household trials still need live integration review. |
| trade | Order and carrier planning on main's existing barter and freight owners. Requires confirmation. No automatic recurring dispatch. |
| incidents | Timed road dispatch, two-fire queue, fire journal and paid repairs. See incidents/README.md. No autonomous activation. |
| utilities/process.patch | Six single-use sealed extraction batches by recipe type. Temporary compiler fixture only. See utilities/process.md. |
| utilities/diagnostics.patch | History and inspection for commissioned services. |
| verification | Host receipt and household scale checks, native interface mock and Android diagnostic parser. No physical device readings. |

Individual timeline files retain historical results on earlier source. Use the handover for current evidence. The diffs are submitted for Dot's review. They leave game owners, acceptance boxes and release workflows untouched.

## Acceptance map for the 58 Astra items

The source checklist is [Astra6.3.md](../Astra6.3.md). Only U01 and U03 are checked there. Entries below identify evidence for review and the remaining work. Grouped IDs share evidence, not blanket acceptance. “Open” means this submission does not establish the requested behavior.

| AS IDs | Current evidence | Remaining review or implementation |
|---|---|---|
| P01, P08, P10, P11 | Resident directory, planning and profiles | Arrival and departure decisions, full lifetime history, large-town continuity |
| P02, P03 | Isolated household pantry and equipment custody | Live allocation, clothing, repair and migration |
| P04, P05, P06 | Local care, leisure, staffing, shared ration and comfort evidence | Disease, individual nutrition and occupation consequences |
| P07 | Parent-loss tie-break tested at the boundary | Deathcare capacity and retirement |
| P09, P12 | Timed watch dispatch and staffing review | Other emergency services and social decisions |
| P13 | Open | Staffed community offices and work requests |
| C01, C02, C09, C11 | Connected parcels, demand, density, reserve policy and approved paid sites | Expand compatible project types and policy effects |
| C03, C04 | Density replacement review and adjacent basin | More upgrade types, compatible footprints and upkeep |
| C05, C06, C13 | Pedestrian queues, weather, road closure and repair | Larger networks, vehicle movement, injury and rerouting |
| C07 | Open | Passenger schedules, boarding, seats and arrival |
| C08, C12 | Existing caravan, named crew and load planning | Vehicle custody, traction, repair and multimodal freight |
| C10 | Current shelter, industry and care milestones displayed on district review | Dot acceptance of display-only behavior |
| U01, U03 | Accepted bounded electricity and wastewater routes | Broader network coverage remains outside these accepted versions |
| U02, U09, U10 | Existing service transactions plus proposed sealed batch receipts | Water pressure, purification, collection and recovery |
| U04, U05, U06 | Open | Seasonal thermal networks, environmental overlays and communications |
| U07 | Sealed extraction demonstrates process accounting only | Advanced power, precision equipment and industrial inputs |
| U08, U11 | Service history, shortages, existing commissioned repairs | Extended fallback, reserve and network coverage |
| T01, T08 | Main barter and currency tested with proposed orders | Broader progression and acceptance |
| T02, T03, T04, T06, T07 | Carrier, order, stock floor and load planning | More partners, recurring dispatch, labor and full automatic priorities |
| T05 | Open | Visitor arrivals and culture services |
| D01, D02, D04, D05 | Controlled fire, routed watch, journal, paid repair and confirmed interim registrations | Live orchestration, evacuation, salvage and whole-session replay |
| D03 | Open | Epidemic and contamination chains |
| M03 | Read-only mock interface | Real host compatibility and authorized integration |
| Q04, Q12 | Receipt ceiling, research replay, household and pedestrian stress | Full town at scale and sustainable long-save strategy |
| Q05, Q06 | Paired Android parser and host panel checks | Physical performance and complete touch coverage |
| Q07, Q08, Q11 | Staged owner tests, save and compiler verification | Historical matrix, rendered and Android builds and shared CI |
