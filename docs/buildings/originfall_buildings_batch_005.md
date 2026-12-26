# OriginFall — Building Catalog: Batch 005

**Status:** Planning only — no implementation authorized.  
**Scope:** BLD-000161–BLD-000200 (40 definitions); cumulative planned count **200 / 10,000**.  
**Industries:** Surface gathering, quarrying, mining, ore preparation, mineral sorting, and mineral storage.  
**Measurement:** t = metric tonne, m³ = cubic meter; labor = **person-hours**. All quantities, yields, and workforce bands below are **illustrative balancing placeholders**, not validated engineering designs, ore grades, or safe operating procedures.

## Catalog rules

1. A gathering, quarrying, or mining building **must bind to an actual finite deposit or renewable resource stock** with a unique deposit ID, location, grade, accessible quantity, and extraction constraints. A facility cannot generate minerals from nothing.
2. **Construction bill of materials and operating recipes are separate.** Listed building materials are initial construction estimates; processing recipes describe one illustrative batch and do not include energy, tool wear, and process-water accounting unless stated.
3. **Ore is not refined metal.** Sorting, crushing, washing, and concentration produce feedstock for later metallurgy (Batch 006). Metal recovery is based on deposit assays, mineralogy, process recovery, and mass balance.
4. Sites require geological suitability, slope/ground stability, flood assessment, safe access, transport, water, land permissions, and environmental protections. Underground works additionally require ventilation, drainage, structural support, and hazard controls.
5. Tailings, spoil, dust, emissions, water withdrawals, erosion, subsidence, habitat damage, and reclamation are modeled. Operations can pause because of exhausted deposits, hazards, missing labor, or inputs.
6. Offscreen facilities run through deterministic simulation; camera visibility only changes meshes, particles, audio, and animations. Simulation outcomes must remain invariant across zoom levels.
7. Historical-era labels indicate a plausible baseline technology, **not an absolute ban** on older methods in later eras. Building recipes can have substitutions, upgrades, and regional variants.
8. Each definition requires 3D construction/completed/damaged visuals, instanced props, and close/mid/far LODs; distant sites use static or aggregate representations.

## Building definitions

Each row provides a distinct functional site. **Site suitability** is necessary but not sufficient; the deposit must actually exist. Workforce is typical simultaneous operating staff, while labor is one-time construction effort.

### BLD-000161 — Surface Stone Gathering Camp

- **Era / function:** Stone Age; resource gathering.
- **Construction bill of materials:** poles 180 kg; thatch 90 kg; cordage 10 kg.
- **Suitable site:** rocky plains, exposed surface-stone stock; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 80 person-hours. **Operating workforce:** 2–5 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** loose stone 100 kg → sorted fieldstone 90 kg + rejects 10 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000162 — River Pebble Collection Station

- **Era / function:** Stone Age; resource gathering.
- **Construction bill of materials:** poles 150 kg; baskets 12; cordage 8 kg.
- **Suitable site:** accessible gravelly riverbank, outside active flood hazard; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 75 person-hours. **Operating workforce:** 2–5 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** river pebbles 100 kg → graded pebbles 92 kg + rejects 8 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000163 — Flint Nodule Gathering Shelter

- **Era / function:** Stone Age; resource gathering.
- **Construction bill of materials:** branches 160 kg; thatch 90 kg; cordage 8 kg.
- **Suitable site:** flint-bearing surface outcrops; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 70 person-hours. **Operating workforce:** 1–4 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** flint nodules 50 kg → tool-grade flint 35 kg + lower-grade stone 15 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000164 — Obsidian Collection Camp

- **Era / function:** Stone Age; resource gathering.
- **Construction bill of materials:** poles 200 kg; stone 300 kg; cordage 10 kg.
- **Suitable site:** safe obsidian-bearing volcanic deposits, outside active hazard zones; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 100 person-hours. **Operating workforce:** 2–4 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** obsidian fragments 50 kg → usable obsidian 38 kg + rejects 12 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000165 — Coastal Cobble Sorting Yard

- **Era / function:** Stone Age; resource gathering.
- **Construction bill of materials:** poles 160 kg; timber decking 0.5 m³; baskets 10.
- **Suitable site:** stable coastal shingle deposit, erosion controls; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 100 person-hours. **Operating workforce:** 2–5 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** cobbles 100 kg → sorted cobbles 90 kg + fines/rejects 10 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000166 — Desert Surface Mineral Camp

- **Era / function:** Stone Age; resource gathering.
- **Construction bill of materials:** shade poles 200 kg; woven mats 150 kg; cordage 12 kg.
- **Suitable site:** mapped surface mineral occurrence, reliable water/logistics; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 110 person-hours. **Operating workforce:** 2–5 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** surface mineral mixture 100 kg → selected mineral 20 kg + gangue 80 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000167 — Mountain Scree Collection Shelter

- **Era / function:** Stone Age; resource gathering.
- **Construction bill of materials:** timber 1 m³; stone 500 kg; roof 120 kg.
- **Suitable site:** stable accessible scree apron, low rockfall risk; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 120 person-hours. **Operating workforce:** 2–5 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** scree stone 100 kg → usable stone 80 kg + rejects 20 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000168 — Clay Hand-Digging Pit

- **Era / function:** Neolithic; resource gathering.
- **Construction bill of materials:** timber 1 m³; stone 300 kg; drainage ditch.
- **Suitable site:** shallow clay deposit, groundwater manageable; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 140 person-hours. **Operating workforce:** 2–6 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** wet clay-rich earth 100 kg → usable clay 75 kg + impurities 25 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000169 — River Sand Gathering Yard

- **Era / function:** Neolithic; resource gathering.
- **Construction bill of materials:** timber 1.5 m³; baskets 16; stone 300 kg.
- **Suitable site:** permitted sand deposit, erosion-safe extraction zone; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 130 person-hours. **Operating workforce:** 2–6 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** sand/gravel mix 100 kg → sand 70 kg + gravel 25 kg + silt 5 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000170 — Salt Flat Harvesting Station

- **Era / function:** Neolithic; resource gathering.
- **Construction bill of materials:** timber 1 m³; clay 0.5 m³; baskets 12.
- **Suitable site:** seasonal salt crust, suitable arid saline flat; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 160 person-hours. **Operating workforce:** 2–6 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** salt crust 100 kg → crude salt 65 kg + sediment/moisture 35 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000171 — Primitive Bedrock Quarry

- **Era / function:** Neolithic; quarrying.
- **Construction bill of materials:** timber 2 m³; stone 1 t; cordage 30 kg.
- **Suitable site:** accessible exposed bedrock, stable quarry face; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 320 person-hours. **Operating workforce:** 4–12 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** quarried rock 1 t → blocks 650 kg + rubble 350 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000172 — Limestone Quarry

- **Era / function:** Bronze Age; quarrying.
- **Construction bill of materials:** timber 5 m³; stone 3 t; iron/bronze fittings 80 kg.
- **Suitable site:** mapped limestone formation, transport route; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 700 person-hours. **Operating workforce:** 8–20 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** limestone rock 1 t → saleable limestone 800 kg + fines 200 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000173 — Sandstone Quarry

- **Era / function:** Bronze Age; quarrying.
- **Construction bill of materials:** timber 5 m³; stone 3 t; metal fittings 80 kg.
- **Suitable site:** sandstone bedrock with safe benches; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 680 person-hours. **Operating workforce:** 8–20 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** sandstone rock 1 t → blocks 700 kg + rubble 300 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000174 — Granite Quarry

- **Era / function:** Iron Age; quarrying.
- **Construction bill of materials:** timber 7 m³; stone 5 t; metal fittings 150 kg.
- **Suitable site:** granite outcrop, low slope instability; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 950 person-hours. **Operating workforce:** 10–30 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** granite rock 1 t → dimension stone 600 kg + aggregate 400 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000175 — Marble Quarry

- **Era / function:** Classical; quarrying.
- **Construction bill of materials:** timber 6 m³; stone 4 t; iron fittings 120 kg.
- **Suitable site:** sound marble deposit, low fracture density; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 900 person-hours. **Operating workforce:** 10–25 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** marble rock 1 t → blocks 550 kg + offcuts 450 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000176 — Slate Quarry

- **Era / function:** Iron Age; quarrying.
- **Construction bill of materials:** timber 5 m³; stone 3 t; metal fittings 100 kg.
- **Suitable site:** slate-bearing formation with usable cleavage; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 760 person-hours. **Operating workforce:** 8–20 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** slate rock 1 t → roofing slate 500 kg + fragments 500 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000177 — Basalt Quarry

- **Era / function:** Iron Age; quarrying.
- **Construction bill of materials:** timber 6 m³; stone 4 t; metal fittings 120 kg.
- **Suitable site:** basalt deposit away from active volcanism; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 850 person-hours. **Operating workforce:** 8–24 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** basalt rock 1 t → usable blocks 650 kg + rubble 350 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000178 — Gypsum Extraction Pit

- **Era / function:** Bronze Age; quarrying.
- **Construction bill of materials:** timber 3 m³; stone 2 t; drainage.
- **Suitable site:** shallow gypsum bed, controlled dust; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 400 person-hours. **Operating workforce:** 5–12 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** gypsum-bearing rock 1 t → gypsum feed 750 kg + waste 250 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000179 — Chalk Quarry

- **Era / function:** Classical; quarrying.
- **Construction bill of materials:** timber 4 m³; stone 2 t; drainage.
- **Suitable site:** chalk formation, stable faces, low groundwater; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 520 person-hours. **Operating workforce:** 6–15 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** chalk rock 1 t → chalk feed 800 kg + spoil 200 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000180 — Industrial Aggregate Quarry

- **Era / function:** Industrial; quarrying.
- **Construction bill of materials:** concrete 100 t; steel 30 t; conveyors/crushers.
- **Suitable site:** large rock deposit, road/rail access, dust buffer; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 4500 person-hours. **Operating workforce:** 20–80 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** rock 1 t → graded aggregate 850 kg + fines 150 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000181 — Alluvial Gold Panning Camp

- **Era / function:** Stone Age; mining/prospecting.
- **Construction bill of materials:** poles 200 kg; timber 0.5 m³; pans/baskets.
- **Suitable site:** mapped placer deposit in accessible stream gravels; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 160 person-hours. **Operating workforce:** 2–6 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** auriferous sediment 1 t → concentrate 10 kg + tailings 990 kg; gold recovery requires assay.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000182 — Shallow Copper Ore Pit

- **Era / function:** Bronze Age; mining/prospecting.
- **Construction bill of materials:** timber 3 m³; stone 2 t; rope 40 kg.
- **Suitable site:** exposed copper-bearing ore body, safe drainage; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 550 person-hours. **Operating workforce:** 5–15 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** copper-bearing rock 1 t → selected ore 300 kg + waste rock 700 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000183 — Tin Ore Streamworks

- **Era / function:** Bronze Age; mining/prospecting.
- **Construction bill of materials:** timber 4 m³; stone 1 t; washing troughs.
- **Suitable site:** cassiterite-bearing alluvial deposits, water access; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 620 person-hours. **Operating workforce:** 5–12 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** tin-bearing gravel 1 t → heavy-mineral concentrate 20 kg + tailings 980 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000184 — Iron Ore Surface Mine

- **Era / function:** Iron Age; mining/prospecting.
- **Construction bill of materials:** timber 6 m³; stone 3 t; fittings 100 kg.
- **Suitable site:** mapped near-surface iron ore deposit; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 850 person-hours. **Operating workforce:** 8–25 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** iron-bearing rock 1 t → selected ore 650 kg + waste 350 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000185 — Coal Drift Mine

- **Era / function:** Industrial; mining/prospecting.
- **Construction bill of materials:** timber supports 12 m³; masonry 15 t; ventilation.
- **Suitable site:** accessible coal seam, safe strata, gas control; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 1800 person-hours. **Operating workforce:** 12–40 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** run-of-mine coal 1 t → cleaned coal 700 kg + refuse 300 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000186 — Primitive Shaft Mine

- **Era / function:** Bronze Age; mining/prospecting.
- **Construction bill of materials:** timber supports 8 m³; rope 100 kg; stone 5 t.
- **Suitable site:** shallow ore body, ground stability and ventilation; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 1100 person-hours. **Operating workforce:** 8–20 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** mined rock 1 t → selected ore 400 kg + waste 600 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000187 — Deep Underground Ore Mine

- **Era / function:** Industrial; mining/prospecting.
- **Construction bill of materials:** concrete 300 t; steel 100 t; hoist/ventilation.
- **Suitable site:** deep economic ore body, geotechnical survey; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 12000 person-hours. **Operating workforce:** 50–250 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** run-of-mine ore 1 t → ore feed 900 kg + development waste 100 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000188 — Open-Pit Metal Mine

- **Era / function:** Industrial; mining/prospecting.
- **Construction bill of materials:** concrete 150 t; steel 50 t; heavy machinery.
- **Suitable site:** large near-surface ore body, slope stability; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 9000 person-hours. **Operating workforce:** 40–200 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** excavated rock 1 t → ore 350 kg + overburden/waste 650 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000189 — Gemstone Prospecting Station

- **Era / function:** Medieval; mining/prospecting.
- **Construction bill of materials:** timber 2 m³; stone 1 t; sorting tables.
- **Suitable site:** known gem-bearing geological zone; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 330 person-hours. **Operating workforce:** 2–8 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** gem-bearing gravel 1 t → gem-bearing concentrate 5 kg + tailings 995 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000190 — Sulfur Collection Station

- **Era / function:** Classical; mining/prospecting.
- **Construction bill of materials:** stone 2 t; timber 1 m³; protective equipment.
- **Suitable site:** accessible sulfur deposit, gas-safe zone; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 380 person-hours. **Operating workforce:** 3–8 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** sulfur-bearing material 100 kg → crude sulfur 50 kg + residues 50 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000191 — Ore Sorting Shelter

- **Era / function:** Bronze Age; mineral processing or logistics.
- **Construction bill of materials:** timber 3 m³; stone 1 t; tables/bins.
- **Suitable site:** near mine or ore transport depot; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 360 person-hours. **Operating workforce:** 3–10 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** mixed ore 1 t → high-grade 400 kg + low-grade 350 kg + reject 250 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000192 — Ore Crushing Yard

- **Era / function:** Iron Age; mineral processing or logistics.
- **Construction bill of materials:** stone 5 t; timber 4 m³; crushers.
- **Suitable site:** near ore source, dust and noise setback; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 750 person-hours. **Operating workforce:** 4–15 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** ore rock 1 t → crushed ore 1 t (size reduction only).
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000193 — Ore Washing Station

- **Era / function:** Bronze Age; mineral processing or logistics.
- **Construction bill of materials:** timber 4 m³; clay 1 m³; troughs.
- **Suitable site:** water source with sediment capture; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 630 person-hours. **Operating workforce:** 4–12 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** dirty ore 1 t + process water → washed ore 800 kg + solids tailings 200 kg + wastewater.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000194 — Gravity Mineral Separation Mill

- **Era / function:** Industrial; mineral processing or logistics.
- **Construction bill of materials:** concrete 40 t; steel 12 t; machinery.
- **Suitable site:** near ore supply, water and tailings management; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 2800 person-hours. **Operating workforce:** 8–30 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** mineral feed 1 t → concentrate 150 kg + tailings 850 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000195 — Stonecutting Workshop

- **Era / function:** Classical; mineral processing or logistics.
- **Construction bill of materials:** stone 5 t; timber 4 m³; iron fittings.
- **Suitable site:** near quarry or construction market; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 700 person-hours. **Operating workforce:** 4–15 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** rough blocks 1 t → cut stone 750 kg + offcuts/dust 250 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000196 — Stone Polishing Workshop

- **Era / function:** Medieval; mineral processing or logistics.
- **Construction bill of materials:** masonry 6 t; timber 3 m³; abrasive tools.
- **Suitable site:** craft district, dust control; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 680 person-hours. **Operating workforce:** 3–12 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** cut stone 1 t + abrasives → polished stone 970 kg + stone dust 30 kg + spent abrasive.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000197 — Gravel Screening Yard

- **Era / function:** Industrial; mineral processing or logistics.
- **Construction bill of materials:** concrete 20 t; steel 6 t; screens.
- **Suitable site:** gravel supply, transport, dust buffer; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 1600 person-hours. **Operating workforce:** 5–18 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** mixed aggregate 1 t → coarse gravel 500 kg + fine gravel 300 kg + sand/fines 200 kg.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000198 — Clay Refining and Settling Yard

- **Era / function:** Classical; mineral processing or logistics.
- **Construction bill of materials:** masonry 5 t; timber 3 m³; settling ponds.
- **Suitable site:** clay source, water and settling space; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 740 person-hours. **Operating workforce:** 4–12 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** clay-rich feed 1 t + water → refined dry-solids clay 700 kg + rejected solids 300 kg + wastewater.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000199 — Mineral Assay Laboratory

- **Era / function:** Industrial; mineral processing or logistics.
- **Construction bill of materials:** masonry 15 t; steel 2 t; glassware/equipment.
- **Suitable site:** mine district or university with reliable utilities; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 1300 person-hours. **Operating workforce:** 3–15 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** ore samples + reagents → grade report + residues; no bulk metal production.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

### BLD-000200 — Mineral Concentrate Storage Depot

- **Era / function:** Industrial; mineral processing or logistics.
- **Construction bill of materials:** concrete 60 t; steel 15 t; covered bins.
- **Suitable site:** near mines/rail/port, drainage and containment; confirm geological stock, stable access, hazard exposure, and permissions.
- **Construction effort:** 2200 person-hours. **Operating workforce:** 3–12 citizens; skill/tool requirements increase with era and mechanization.
- **Illustrative operating recipe:** incoming concentrate → stored concentrate; handling loss tracked, no creation.
- **Dependencies:** supply of extractable material or delivered feedstock, workers, appropriate tools/equipment, access routes, storage, maintenance; water/energy/ventilation when process demands.
- **World effects:** stock depletion or input consumption, material transport, spoil/tailings or other residues, landscape disturbance; assess dust, runoff, worker safety, and restoration as relevant.
- **Visual/LOD:** near-view workers and equipment animate; medium view simplifies; distant view uses low-poly/static proxy; offscreen production remains active.

## Geography-driven availability

| Terrain | Typical opportunities | Constraints |
|---|---|---|
| Forest and forest edge | Surface stones, clay, stream placer deposits, quarry access | Vegetation clearance, erosion, habitat protection |
| Desert and salt flats | Salt crust, gypsum, exposed ores, surface minerals | Water scarcity, heat, dust, fragile deposits |
| Mountains | Bedrock quarries, ore veins, scree stone | Landslides, rockfall, steep transport grades |
| Riverbanks | Pebbles, sand, gravel, alluvial heavy minerals | Floods, bank erosion, water-quality restrictions |
| Lakeshores | Sediments, clay, selected evaporites where geologically present | Shoreline ecology, variable water levels |
| Plains | Shallow clay, sand/gravel, sedimentary resources | Soil loss, agriculture conflicts, groundwater |
| Coast | Shingle, certain sands and evaporites | Coastal erosion, tides, habitat constraints |
| Volcanic regions | Obsidian, basalt, pumice, sulfur where present | Ash, toxic gas, unstable ground, active hazards |

## Example integrated chains

```text
Flint outcrop → Flint gathering → Knapping workshop → Stone blades/tools
Clay deposit → Clay pit → Refining yard → Pottery/brick kiln (later batch)
Limestone deposit → Limestone quarry → Crushing → Lime kiln / cement works (later batches)
Copper ore body → Ore pit → Sorting → Crushing/Washing → Copper smelter (Batch 006)
Iron ore body → Surface mine → Crushing → Concentration → Bloomery/blast furnace (Batch 006)
River placer → Panning → Assay/processing → Recovered mineral/metal (separate recipe)
Stone quarry → Stonecutting → Polishing → Masonry / monuments / housing
```

## Simulation and data requirements for Dot

Store separate canonical records for `building_id`, `deposit_id`, `resource_id`, `construction_recipe_id`, `operating_recipe_id`, `site_rule_id`, `technology_id`, and `asset_family_id`. Do not mint resource IDs until reconciled with the canonical 10,000-resource catalog. For each deposit track original quantity, remaining quantity, accessible fraction, ore grade distribution, recovery, and any regeneration (usually **none** for minerals). Track both wet and dry mass when washing or settling; water and dissolved solids must not silently vanish. Process energy and consumables must be included in final recipes.

**Construction stages:** survey → site clearance/earthworks → stabilization/foundations → structure/equipment → commissioning. For primitive camps, stages may collapse; for deep mines, add shafts, ventilation, drainage, and safety systems. Construction and operation pause when a prerequisite is missing.

**Placement scoring:** hard constraints (no deposit, prohibited zone, lethal active hazard, impossible access) cause rejection; conditional constraints (poor road, steep terrain, flooding mitigable with technology) raise costs and risks. Site-specific rules override broad biome tags.

**Performance:** deposits are spatially indexed; update remote extraction by event/batch rather than per-frame AI. Inventory movements and depleted quantities must be deterministic and save/load safe. Camera movement cannot alter outputs. Visual chunk unloading must not delete facility state.

## Validation checklist

- [ ] Exactly 40 unique IDs from BLD-000161 through BLD-000200.
- [ ] Every extraction building requires a verified deposit or finite surface stock.
- [ ] Each operating recipe conserves accounted solids; liquids/gases are added in finalized recipes.
- [ ] No ore-processing recipe directly creates refined metal without metallurgical steps.
- [ ] Every building has construction materials, site criteria, workforce, and visual LOD rules.
- [ ] Environmental effects and closure/reclamation states are represented.
- [ ] Save/load and offscreen simulation produce consistent outcomes.
- [ ] No actual Godot implementation until explicitly authorized.

## Catalog continuity

| Batch | IDs | Focus | Count |
|---|---|---|---:|
| 001 | 000001–000040 | Primitive settlement | 40 |
| 002 | 000041–000080 | Agriculture, livestock, fishing | 40 |
| 003 | 000081–000120 | Animal and plant processing | 40 |
| 004 | 000121–000160 | Forestry and wood manufacturing | 40 |
| **005** | **000161–000200** | **Mining, quarrying, minerals** | **40** |
| **Total** | | | **200** |

**Next planned batch:** Batch 006, BLD-000201–BLD-000240 — smelting, metallurgy, forging, casting, and metal manufacturing. Dedicated biome-specific residential and gathering batches remain planned without changing these IDs.
