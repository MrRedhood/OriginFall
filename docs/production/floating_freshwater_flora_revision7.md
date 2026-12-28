# Revision 7: shallow floating freshwater biomass
Independent OriginFall world only. The new flora seed contract extends revision 6; old worlds, old receipt mappings, reference world and OriginAI geographic receipt are not migrated or reinterpreted. No new primary art.

## Resource and habitat
- PLT-000185 Duckweed biomass → canonical `duckweed_biomass`.
- PLT-000186 Azolla biomass → canonical `azolla_biomass`.
- Existing original model and finite plant growth profile; each mature logical patch starts with up to 12 game units, recovers 1 per suitable game day, reaches maturity after 90 suitable game days, germination 7 days, life span 1095 simulated days. The existing internal `edible` stock lane represents raw biomass, **not human food, a medical treatment or a production recipe**.
- New sparse stable source grid: 16 m, .12 selection gate, only physically shallow (.15–1.5 m), freshwater, nonfictional lake basin (landform 40) with suitable climate, water margin and a reachable dry shore witness. Cooler duckweed and warmer azolla have separate annual conditions and dormancy rules; this is game-balancing, not a universal biological prediction.
- Source remains unique under rebase, no alterations to previous land selection. No spawning in river, deep lake, saltwater, fictional water, or ocean. A 9-point wet/dry patch probe gates aquatic checks across the remaining 512 m tile; the 12% deterministic prefilter avoids most extra samples. Four new automatic floating slots are taken from existing spare slots (maximum 160 per patch retained); prior 128-land automatic prefix is never evicted. No new global world scan or mass allocation.
- Player can explicitly collect only from real dry land ≤4 m, within a 1.5 m elevation difference and valid short physical shoreline segment, calm/unfrozen weather. Ownership remains in ecology until transaction, stock goes only to existing production inventory. Receipts retain exact dry actor witness, validated upon load. No duplicate action credit or invented stock.
- The surface presenter projects up to five copies of the existing tiny mat mesh onto actual water triangulation, with bounded surface deviation and ground clearance. One source identity/lifecycle, not five plants. Mixed shoreline mesh without adequate actual surface has no fabricated visible patch. Offscreen source biology remains authoritative. This deliberately sparse first pass does not create generic underwater geometry or represent aquatic transport.
- No boats, swimming, diving, marine extraction, fast river gathering or real-world ingestion/treatment guidance.

## Species reference context (general habitat only)
- Kew, Lemna minor: https://powo.science.kew.org/taxon/urn%3Alsid%3Aipni.org%3Anames%3A526194-1/general-information
- FAO, Azolla freshwater floating morphology: https://www.fao.org/4/i1141e/i1141e02.pdf#page=1
- FAO, still water aquatic habitat overview: https://www.fao.org/4/ar126e/ar126e.pdf#page=110

## Verification and limitations
The actual generated signed-seed examples (+1234567 and -1234567) cover both exact species at distinct shore locations. Existing opaque water renderer does not support realistic visible submerged marine vegetation or player access; those remain separate work. Tiny floating models are intentionally at approximate existing game scale; no physical Android FPS or mobile touch acceptance has been measured.

Additional actual check: both pinned positive-seed sources automatically admitted at 129 total records per patch (128 prior terrestrial records plus one aquatic source). The two actual shore patch operations took 191 ms and 170 ms in the host probe; not mobile latency. A 365-day weather check found 37 real freeze/storm denials, and 41 total checks passed. A separate concurrent host sample of 25 terrain chunks showed 456 previous rows and 457 current rows (one visible aquatic source), 8.907 s vs 4.091 s. Load differed, so this is a bounded-work observation, **not** an asserted speedup or device benchmark.
