# OriginFall — Building Catalog Batch 001

**Status:** Planning specification only. No game implementation authorized.

## Common conventions
- Quantities are provisional game-balancing estimates, not engineering bills of materials.
- `kg` = kilograms of dry material unless specified; `m3` = cubic meters; `h` = person-hours at baseline tool level T1.
- Material requirements are delivered and consumed by construction stage; alternative recipes may substitute materials subject to constraints.
- Capacity is maximum nominal occupancy or storage, not guaranteed productivity.
- Every building has a persistent instance ID distinct from its definition ID.
- No camera/rendering state may affect construction, occupancy, storage, or decay simulation.
- Resource names are provisional aliases; Dot must reconcile them with canonical resource IDs before implementation.

## Primitive shelters (BLD-000001–BLD-000010)

### BLD-000001 — Lean-to Branch Shelter
- **Era / function:** Paleolithic; temporary shelter; 2 persons; footprint 3 × 2 m.
- **Materials:** straight branches 90 kg; flexible twigs 25 kg; broad leaves 45 kg; plant-fiber cord 3 kg; stones for anchoring 60 kg.
- **Site:** dry or drained ground; slope <= 12°; protected from prevailing wind; preferably woodland edge. Avoid flood channels and dead trees.
- **Tools/labor:** T0+; 18 h T1-equivalent; gather (6 h), frame (7 h), cover (5 h).
- **Operation:** no staff; poor cold-weather insulation; fuel required separately for warmth; annual cover replacement ~50% in wet climate.
- **Assets:** frame, leaf cover, collapsed/ruined variants; 3 LODs.

### BLD-000002 — Reed Windbreak
- **Era / function:** Paleolithic; wind shelter; 2 persons; footprint 3 × 2 m.
- **Materials:** reeds 85 kg; poles 45 kg; cordage 2 kg; anchor stones 35 kg.
- **Site:** near reedbeds but above seasonal flood line; slope <= 10°; orient against prevailing wind.
- **Tools/labor:** T0+; 14 h; poles (5 h), weaving (7 h), anchors (2 h).
- **Operation:** no rainproof roof; rapid deterioration in persistent rain; replace 30–70% reeds yearly.
- **Assets:** reed wall segments, tied poles, weathered version; 3 LODs.

### BLD-000003 — Hide Tent
- **Era / function:** Paleolithic; portable shelter; 4 persons; footprint 4 × 4 m.
- **Materials:** poles 110 kg; prepared hides 10 pieces (~70 kg total); sinew/cord 8 kg; stakes 20 kg.
- **Site:** relatively level drained terrain; slope <= 8°; avoid high wind exposure without extra anchoring.
- **Tools/labor:** T1+; 28 h first assembly, 8 h re-erection if components retained.
- **Operation:** movable; periodic hide repair; waterproofing quality depends on tanning and seams.
- **Assets:** assembled, packed, weathered, snow-covered; 3 LODs.

### BLD-000004 — Brushwood Dome Hut
- **Era / function:** Paleolithic; 4 persons; footprint diameter 5 m.
- **Materials:** flexible saplings 260 kg; brushwood 140 kg; grasses 90 kg; cord 7 kg; mud sealing 0.25 m3.
- **Site:** forest/woodland, firm drained soil, slope <= 10°.
- **Tools/labor:** T1+; 65 h; site (8), frame (22), thatch (25), sealing (10).
- **Operation:** moderate wind protection; replace thatch regularly; fire vulnerability high.
- **Assets:** dome ribs, layered brush roof, construction states; 4 LODs.

### BLD-000005 — Grass-Thatch Roundhouse
- **Era / function:** Mesolithic–Neolithic; 5 persons; diameter 6 m.
- **Materials:** timber poles 420 kg; woven branches 180 kg; thatch 380 kg; daub 0.8 m3; cordage 12 kg.
- **Site:** firm soil, slope <= 8°, access to grassland and water; avoid seasonal flooding.
- **Tools/labor:** T2+; 150 h; ground (20), frame (50), walls (40), roof (40).
- **Operation:** thatch replacement every few years depending on climate; smoke ventilation needed.
- **Assets:** open frame, daub wall, finished, damaged; 4 LODs.

### BLD-000006 — Pit House
- **Era / function:** Mesolithic–Neolithic; 5 persons; footprint 6 × 5 m, pit depth ~0.8 m.
- **Materials:** excavated soil 20 m3 (onsite spoil); timber 0.9 m3; thatch 260 kg; stone lining 1.2 t; cordage 10 kg.
- **Site:** well-drained soil, groundwater deeper than excavation; slope <= 6°; prohibited in high flood risk or shallow groundwater without drainage technology.
- **Tools/labor:** T1+; 230 h; excavate (110), lining (40), frame (45), roof (35).
- **Operation:** thermal stability benefit; moisture risk if drainage fails.
- **Assets:** excavation, exposed roof framing, completed and flooded states; 4 LODs.

### BLD-000007 — Rock Overhang Enclosure
- **Era / function:** Paleolithic; 6 persons; enclosure footprint 5 × 3 m.
- **Materials:** fieldstone 1.5 t; branches 130 kg; hides 4 pieces; cordage 4 kg.
- **Site:** existing stable rock overhang required; rockfall survey mandatory; dry floor; no unstable cliff face.
- **Tools/labor:** T1+; 85 h; inspection (10), wall (45), screens (30).
- **Operation:** low roofing cost; rockfall hazard and limited expansion.
- **Assets:** rock-overhang attachment pieces and entrance screen; 3 LODs.

### BLD-000008 — Timber Post Shelter
- **Era / function:** Neolithic; 4 persons; footprint 5 × 4 m.
- **Materials:** roundwood 1.8 m3; branches 140 kg; thatch 300 kg; stone post packing 0.7 t; cordage 9 kg.
- **Site:** woodland access, soil capable of supporting posts, slope <= 10°; avoid rot-prone saturated ground.
- **Tools/labor:** T2+; 175 h; post holes (40), frame (65), roof (70).
- **Operation:** open sides, limited winter suitability; post decay over time.
- **Assets:** posts, roof trusses, thatch, damage states; 4 LODs.

### BLD-000009 — Snow Shelter
- **Era / function:** Cold-climate survival; 2 persons; footprint diameter 3.5 m.
- **Materials:** compacted snow 4.5 m3; insulating hides 2 pieces; optional ice blocks 0.5 m3.
- **Site:** persistent compactable snow, low avalanche risk, suitable cold temperatures; prohibited where snow rapidly melts.
- **Tools/labor:** T1+; 32 h; block preparation (15), structure (13), vent (4).
- **Operation:** requires ventilation; short-lived in warm weather; no combustible indoor fire without ventilation and safety safeguards.
- **Assets:** snow-block construction, completed, melted/collapsed; 3 LODs.

### BLD-000010 — Raised Wetland Hut
- **Era / function:** Neolithic; 4 persons; footprint 5 × 4 m; floor elevated ~1.2 m.
- **Materials:** timber 3.2 m3; reeds 240 kg; cordage 18 kg; wooden pegs 70 pieces; stone anchors 0.4 t.
- **Site:** shallow wetland or floodplain with stable pile-bearing substrate; avoid deep unstable peat absent advanced foundations; account for flood height.
- **Tools/labor:** T2+; 290 h; piles (120), platform (85), walls/roof (85).
- **Operation:** flood protection within design level; timber rot and insect damage risks.
- **Assets:** piles, platform, completed, flood and decay states; 4 LODs.

## Early permanent housing (BLD-000011–BLD-000020)

### BLD-000011 — Wattle-and-Daub Cottage
- **Era / function:** Neolithic; 5 persons; 7 × 5 m.
- **Materials:** timber 3.0 m3; flexible branches 320 kg; clay-rich daub 2.0 m3; straw 220 kg; thatch 450 kg; stone 0.8 t.
- **Site:** firm drained land, slope <= 8°; clay and timber accessible; drainage needed in heavy rain.
- **Tools/labor:** T2+; 430 h; foundation (60), frame (130), walls (140), roof (100).
- **Operation:** periodic replastering and thatch replacement; high fire risk.
- **Assets:** exposed lattice, daub stages, complete, ruined; 4 LODs.

### BLD-000012 — Adobe Brick House
- **Era / function:** Neolithic–Bronze Age; 6 persons; 8 × 6 m.
- **Materials:** adobe bricks 4,800 pieces; earthen mortar 1.4 m3; timber 2.2 m3; reeds 180 kg; limewash 80 kg (optional).
- **Site:** dry to semi-arid climate preferred; slope <= 6°; raised plinth/drainage in wetter climates.
- **Tools/labor:** T2+; 680 h including onsite brick drying; foundation (110), walls (330), roof (180), finishing (60).
- **Operation:** moisture damage if unprotected; high thermal mass.
- **Assets:** brick stacks, wall lifts, completed, rain damage; 4 LODs.

### BLD-000013 — Fieldstone Cottage
- **Era / function:** Neolithic onward; 5 persons; 7 × 6 m.
- **Materials:** fieldstone 18 t; earthen/lime mortar 2.0 m3; timber 2.0 m3; thatch/slate 0.8 t.
- **Site:** load-bearing stable soil or bedrock; slope <= 10°; access to stone quarry/fieldstone.
- **Tools/labor:** T2+; 1,050 h; foundations (190), walls (500), roof (260), finish (100).
- **Operation:** durable walls; roofing maintenance; poor insulation unless upgraded.
- **Assets:** foundation, wall lifts, roof, weathering; 4 LODs.

### BLD-000014 — Timber Longhouse
- **Era / function:** Neolithic onward; 15 persons; 18 × 7 m.
- **Materials:** roundwood/timber 15 m3; thatch 1.4 t; stone footings 4 t; cordage/wooden pegs 80 kg.
- **Site:** woodland region, firm soil, slope <= 5°; long clear plot; wind alignment considered.
- **Tools/labor:** T2+; 1,400 h; footings (170), frame (550), walls (300), roof (380).
- **Operation:** communal living; smoke, fire, and sanitation risks.
- **Assets:** modular frame bays, wall panels, roof variants; 4 LODs.

### BLD-000015 — Courtyard Mudbrick House
- **Era / function:** Bronze Age; 8 persons; 12 × 10 m including courtyard.
- **Materials:** mud bricks 9,500 pieces; earthen mortar 3 m3; timber 3.5 m3; reed roofing 0.7 t; plaster 0.9 m3.
- **Site:** dry warm climate, level ground <= 5°; access to water and clay.
- **Tools/labor:** T2+; 1,300 h; base (160), walls (630), roof (310), plaster (200).
- **Operation:** shaded courtyard benefit; periodic plaster upkeep.
- **Assets:** modular courtyard walls, rooms, shade structures; 4 LODs.

### BLD-000016 — Fired-Brick Cottage
- **Era / function:** Bronze/Iron Age onward; 5 persons; 8 × 6 m.
- **Materials:** fired bricks 7,500 pieces; lime mortar 2.1 m3; timber 2.8 m3; roof tiles 650 pieces; stone footing 2 t.
- **Site:** firm drained soil, slope <= 8°; brick supply and transport access.
- **Tools/labor:** T3+; 1,100 h; foundation (160), walls (500), roof (300), finish (140).
- **Operation:** durable envelope, moderate fuel demand for heating by climate.
- **Assets:** brick bonds, tile roofs, plaster variants, damaged states; 4 LODs.

### BLD-000017 — Stilt Village House
- **Era / function:** Neolithic onward; 6 persons; 8 × 6 m, elevated ~1.5 m.
- **Materials:** timber 6.0 m3; bamboo/reed panels 350 kg; thatch 650 kg; pegs/cordage 40 kg.
- **Site:** seasonal shallow floodplain or lakeshore with suitable pile foundations; account for water level and erosion.
- **Tools/labor:** T2+; 740 h; piles (280), deck (180), walls (130), roof (150).
- **Operation:** periodic pile inspection; flood resilience within limits.
- **Assets:** stilt modules, ladders, decks, roof variants; 4 LODs.

### BLD-000018 — Earth-Sheltered Dwelling
- **Era / function:** Neolithic onward; 6 persons; 9 × 6 m.
- **Materials:** excavation 30 m3; stone retaining walls 8 t; timber 4 m3; waterproof clay 2 m3; thatch/turf 1.2 t.
- **Site:** stable hillside with drainage; slope 10–25°; avoid landslide and groundwater hazards.
- **Tools/labor:** T2+; 1,050 h; excavation (350), retaining (290), roof (260), drainage (150).
- **Operation:** good thermal buffering; drainage failure risk.
- **Assets:** terrain-cut entrance, retaining walls, turf roof; 4 LODs.

### BLD-000019 — Plastered Stone House
- **Era / function:** Classical onward; 6 persons; 9 × 7 m.
- **Materials:** dressed stone 22 t; lime mortar 3.0 m3; timber 3.5 m3; lime plaster 1.2 m3; roof tiles 950 pieces.
- **Site:** firm foundations, slope <= 8°, access to masonry labor.
- **Tools/labor:** T3+; 1,750 h; foundation (240), walls (800), roof (440), plaster (270).
- **Operation:** high durability; periodic roof/plaster repair.
- **Assets:** masonry courses, plaster states, roof variants; 4 LODs.

### BLD-000020 — Early Urban Rowhouse
- **Era / function:** Classical–Medieval; 8 persons; 6 × 12 m, 2 floors.
- **Materials:** fired bricks 18,000 pieces; lime mortar 4.2 m3; timber 6 m3; roof tiles 1,100 pieces; iron fittings 80 kg.
- **Site:** planned street frontage, stable soil, fire access, sanitation; slope <= 5°.
- **Tools/labor:** T3+; 2,500 h; foundation (300), walls (1,100), floors (550), roof (350), finish (200).
- **Operation:** higher density; fire spread and wastewater demand.
- **Assets:** facade modules, floor layers, balconies, roof variants; 4 LODs.

## Storage and food preservation (BLD-000021–BLD-000030)

### BLD-000021 — Raised Basket Cache
- **Era / function:** Paleolithic; dry food storage 250 kg; 2 × 2 m.
- **Materials:** poles 80 kg; woven branches 55 kg; baskets 6 pieces; cordage 4 kg; leaf cover 20 kg.
- **Site:** dry elevated ground, pest-resistant supports, near camp but away from flooding.
- **Tools/labor:** T1+; 36 h.
- **Operation:** spoilage and pest losses based on humidity, sealing, and food type.
- **Assets:** raised platform, basket clusters, weathered state; 3 LODs.

### BLD-000022 — Underground Storage Pit
- **Era / function:** Neolithic; dry food storage 600 kg; diameter 2 m.
- **Materials:** excavation 3.5 m3; clay lining 0.5 m3; straw 65 kg; timber lid 120 kg.
- **Site:** dry permeable soil with low groundwater, no flood risk; slope <= 5°.
- **Tools/labor:** T1+; 90 h.
- **Operation:** temperature benefit; spoilage increases with seepage or poor sealing.
- **Assets:** excavation, lined pit, sealed cover; 3 LODs.

### BLD-000023 — Clay Jar Storehouse
- **Era / function:** Neolithic–Bronze Age; storage 2 t equivalent; 5 × 4 m.
- **Materials:** timber 1.6 m3; adobe bricks 1,500 pieces; thatch 220 kg; storage jars 35 pieces.
- **Site:** drained settlement center, shaded, road/path access.
- **Tools/labor:** T2+; 280 h.
- **Operation:** protects sealed goods; breakage and pest risk.
- **Assets:** jar racks, shelving, doors; 4 LODs.

### BLD-000024 — Raised Timber Granary
- **Era / function:** Neolithic onward; grain capacity 5 t; 6 × 5 m.
- **Materials:** timber 4.2 m3; thatch 400 kg; stone footing 1.2 t; clay daub 0.6 m3; rodent baffles 8 pieces.
- **Site:** well-drained high ground, air circulation, cart access preferred.
- **Tools/labor:** T2+; 510 h.
- **Operation:** grain loss depends on moisture, insects, rodents, ventilation.
- **Assets:** raised legs, bins, roof and doors; 4 LODs.

### BLD-000025 — Smoke-Drying Hut
- **Era / function:** Paleolithic onward; preservation 80 kg food per batch; 4 × 3 m.
- **Materials:** timber 1.2 m3; clay 0.7 m3; stone hearth 0.7 t; racks 6 pieces; thatch 180 kg.
- **Site:** near food source and fuel, downwind of housing, fire clearance required.
- **Tools/labor:** T1+; 220 h.
- **Operation:** consumes wood fuel, labor, raw meat/fish; yields preserved food with mass loss; fire risk.
- **Assets:** smoke plume only at close LOD, racks, hearth; 4 LODs.

### BLD-000026 — Root Cellar
- **Era / function:** Neolithic onward; root vegetable capacity 3 t; 6 × 4 m.
- **Materials:** excavation 20 m3; stone 6 t; timber 1.6 m3; clay seal 0.8 m3; ventilation ducts 2 pieces.
- **Site:** stable hillside or well-drained soil, low groundwater, shaded.
- **Tools/labor:** T2+; 460 h.
- **Operation:** temperature/humidity preservation; flooding can destroy stores.
- **Assets:** earth-covered mound, entrance, vents; 4 LODs.

### BLD-000027 — Community Granary
- **Era / function:** Bronze Age onward; grain capacity 30 t; 12 × 8 m.
- **Materials:** fired bricks 12,000 pieces; lime mortar 3 m3; timber 8 m3; roof tiles 1,500 pieces; storage bins 12 pieces.
- **Site:** dry central logistics area, road access, firebreaks, pest management.
- **Tools/labor:** T3+; 2,000 h.
- **Operation:** staff 2–4; security and inventory controls; loss rates depend on maintenance.
- **Assets:** large modular walls, doors, grain bins; 4 LODs.

### BLD-000028 — Salted-Food Store
- **Era / function:** Bronze Age onward; preserved food capacity 5 t; 7 × 5 m.
- **Materials:** stone 8 t; lime mortar 1.5 m3; timber 2 m3; ceramic containers 80 pieces; roof tiles 650 pieces.
- **Site:** cool dry site, accessible salt supply and transport.
- **Tools/labor:** T2+; 750 h.
- **Operation:** consumes containers and replacement salt as needed; spoilage tied to salt level and moisture.
- **Assets:** sealed bins, barrels, hanging racks; 4 LODs.

### BLD-000029 — Ice House
- **Era / function:** Classical onward in suitable climates; ice storage 15 t; 8 × 6 m.
- **Materials:** excavation 45 m3; stone 16 t; insulating straw 1.5 t; timber 3 m3; clay waterproofing 2 m3.
- **Site:** shaded, cool, low groundwater, drainage; seasonal natural ice supply or later artificial ice.
- **Tools/labor:** T3+; 1,250 h.
- **Operation:** ice loss depends on temperature/insulation; does not generate ice.
- **Assets:** thick insulated walls, entry, ice blocks; 4 LODs.

### BLD-000030 — Early Trade Warehouse
- **Era / function:** Classical onward; mixed cargo capacity 50 t; 15 × 10 m.
- **Materials:** stone 35 t; timber 12 m3; lime mortar 5 m3; roof tiles 2,500 pieces; iron fittings 150 kg.
- **Site:** beside road/port/market, stable drained ground, loading access.
- **Tools/labor:** T3+; 3,500 h.
- **Operation:** staff 3–8; handling throughput and theft/fire losses depend on infrastructure.
- **Assets:** modular bays, loading doors, crates, carts; 4 LODs.

## Settlement infrastructure (BLD-000031–BLD-000040)

### BLD-000031 — Communal Fire Hearth
- **Era / function:** Paleolithic; cooking/warmth for 15 people; 3 × 3 m.
- **Materials:** heat-tolerant stones 0.6 t; packed clay 0.3 m3; ash pit excavation 0.5 m3.
- **Site:** central but fire-safe clearing; no overhanging flammable canopy; wind considerations.
- **Tools/labor:** T0+; 24 h.
- **Operation:** consumes fuel and food inputs; ash and smoke output.
- **Assets:** hearth stones, embers and smoke at close LOD; 3 LODs.

### BLD-000032 — Rainwater Catchment Pit
- **Era / function:** Neolithic; water capacity 8 m3; 4 × 3 m.
- **Materials:** excavation 12 m3; clay lining 2 m3; stone edging 1 t; timber cover 150 kg.
- **Site:** rainfall catchment, stable soil, protected from contamination; requires rainfall/runoff input.
- **Tools/labor:** T1+; 190 h.
- **Operation:** stores but does not create water; evaporation, contamination, leakage.
- **Assets:** lined basin, cover, water-level variants; 3 LODs.

### BLD-000033 — Hand-Dug Well
- **Era / function:** Neolithic onward; water extraction subject to aquifer yield; shaft depth variable.
- **Materials:** excavation variable (example 15 m3); stone lining 7 t; timber support 0.8 m3; rope 20 m; bucket 2 pieces.
- **Site:** accessible groundwater, safe water quality, separation from latrines; unsuitable where aquifer absent.
- **Tools/labor:** T2+; example 900 h at 8 m depth, scales with geology and depth.
- **Operation:** water output limited by recharge and lifting labor; contamination and collapse risks.
- **Assets:** shaft head, bucket/rope, masonry ring; 4 LODs.

### BLD-000034 — Village Latrine
- **Era / function:** Neolithic onward; serves ~20 people; 4 × 3 m.
- **Materials:** excavation 5 m3; timber 0.8 m3; thatch 120 kg; clay 0.4 m3.
- **Site:** down-gradient from water sources, adequate separation from wells, non-flooding ground, accessible path.
- **Tools/labor:** T1+; 130 h.
- **Operation:** waste accumulates; periodic emptying/closure; contamination risk if badly sited.
- **Assets:** pit, enclosure, roof, full/closed states; 3 LODs.

### BLD-000035 — Palisade Segment
- **Era / function:** Neolithic onward; defense; 10 m segment, ~2.5 m tall.
- **Materials:** sharpened timber posts 5 m3; stone packing 1.5 t; rope/pegs 20 kg.
- **Site:** settlement boundary, stable soil, slope <= 15° or retaining works; continuous segments needed for defense.
- **Tools/labor:** T2+; 350 h per segment.
- **Operation:** no staffing alone; degrades from weather and attack; defense depends on gaps/gates.
- **Assets:** instanced segment modules, damaged/breached states; 4 LODs.

### BLD-000036 — Timber Watchtower
- **Era / function:** Neolithic onward; observation for 2 guards; 4 × 4 m, height 7 m.
- **Materials:** timber 5 m3; stone footings 2 t; rope/pegs 45 kg; thatch 90 kg.
- **Site:** elevated stable ground, sightlines, access from settlement; wind and structural exposure considered.
- **Tools/labor:** T2+; 620 h.
- **Operation:** 1–2 guards; visibility affected by terrain, weather, and lighting.
- **Assets:** timber lattice, ladder, platform, signal fire variant; 4 LODs.

### BLD-000037 — Village Meeting Shelter
- **Era / function:** Neolithic onward; assembly capacity 35 people; 10 × 8 m.
- **Materials:** timber 6 m3; thatch 850 kg; stone footings 2 t; cordage 35 kg.
- **Site:** accessible central village land, firm ground, low flood risk.
- **Tools/labor:** T2+; 750 h.
- **Operation:** meetings, governance and cultural events; no automatic governance bonus without actual institutions.
- **Assets:** open hall, seating, roof and decoration variants; 4 LODs.

### BLD-000038 — Dirt Road Segment
- **Era / function:** Neolithic onward; transport; 100 m × 3 m segment.
- **Materials:** excavation/earthwork 30 m3; compacted soil 90 m3; gravel 0–15 m3 depending on drainage.
- **Site:** connected route, manageable slope, drainage; bridges/causeways required at crossings.
- **Tools/labor:** T1+; 600 h on easy terrain; much higher in difficult ground.
- **Operation:** travel speed depends on rain, rutting, maintenance, and vehicle load.
- **Assets:** terrain decals/mesh strips, rut and mud variants; LOD adapted to terrain rendering.

### BLD-000039 — Wooden Footbridge
- **Era / function:** Neolithic onward; pedestrian crossing; 8 m span × 1.5 m wide.
- **Materials:** timber 3.5 m3; stone abutments 4 t; wooden pegs/cordage 40 kg.
- **Site:** narrow stream, sound banks, manageable flood/scour risk; span within available timber engineering.
- **Tools/labor:** T2+; 500 h.
- **Operation:** load capacity limited; flood and rot risks; repair required.
- **Assets:** abutments, beams, decking, damaged state; 4 LODs.

### BLD-000040 — Village Pottery Kiln
- **Era / function:** Neolithic onward; pottery output per batch based on clay, fuel and firing skill; 5 × 4 m.
- **Materials:** refractory clay 2.5 m3; fired/air-dried bricks 1,000 pieces; stone 1.5 t; timber shelter 0.6 m3.
- **Site:** clay and fuel supply, fire-safe distance from homes, ventilation, dry ground.
- **Tools/labor:** T2+; 480 h; kiln base (120), chamber (250), shelter (110).
- **Operation:** clay + fuel + labor -> fired pottery, rejects, smoke and ash; weather and firing control affect yield.
- **Assets:** kiln, chimney/vent, firing glow/smoke close-up, cooled state; 4 LODs.

## Location evaluation and construction mechanics
- **Hard gates:** required deposit or groundwater absent; physically unsafe unmitigated slope/ground; protected or prohibited zoning; missing critical technology.
- **Soft modifiers:** distance to resources, transport quality, climate fit, wind exposure, worker skill, local hazard probabilities.
- **Site rating:** 0–100 derived from documented factor weights; rating affects time, cost, maintenance, and safety, not automatic creation of resources.
- **Stages:** survey -> clearing -> foundation/excavation -> frame/walls -> roof/enclosure -> finishing/commissioning; omit inapplicable stages.
- **Progress:** per-stage work units; progress only with available delivered materials, labor, tools, and dependencies; cap parallel work by site capacity.
- **Weather:** rain delays earthen walls; freezing changes masonry work; extreme wind delays elevated framing; climate affects long-term durability.
- **Transport:** no teleportation; materials held in source inventories until physically delivered; reserve and consume inventory transactionally.
- **Abandonment:** unfinished structures persist and deteriorate; materials may be salvaged with losses.
- **Simulation vs rendering:** building state and production continue at all camera distances; animation LOD and chunk unloading never change world outcomes.
- **Determinism:** fixed simulation ticks or event scheduling, seeded RNG, save/load reproducibility, integer/fixed-point stock ledgers where practical.

## Next batches
- Batch 002: agriculture, livestock and fishing buildings.
- Batch 003: forestry, clay/stone extraction and early mines.
- Batch 004: workshops, metallurgy and early manufacturing.
- Batch 005: water, sanitation, markets, transport and civic infrastructure.

## Dot handoff
Preserve this as a planning-only catalog. Validate provisional resource aliases against the canonical resource database, avoid duplicate building IDs, and keep recipe, site-rule, operation and asset records separable. Do not implement the game until explicitly authorized.
