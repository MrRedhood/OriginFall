# Starter market placement: exact operational access preview

The original functional Starter Market (`BLD-930002`) had no access ring and opened its placement at 35m camera zoom. This change shows the owner-backed **160m manual stock access**, separate **160m local cargo reach** and **camp-within-160m communal ration-release eligibility**. The visual ring is planned only: 320m diameter, amber/red depending on site status, camera framed at least464m while retaining pinch/pan. The guide explicitly requires completed market, owned lots, paid local carrier where applicable and genuine camp ration need/idle citizen. It is not household service coverage, automatic deliveries, a new economy or a tax/currency charge. Existing heating, cooling, water and historical planning rings are unchanged.

After the cloud interruption the earlier reconstructed patch was recovered from GitHub blob `0a4921668889835f6fa771b74ae2de08d585eebb` (exact Git object hash), applied cleanly to the source tree and staged as local git revision `7efa195b68af476a70716ca07ab28ff588caf3dc`. 210-pack developer stage, 656 exact Git blobs, actual Godot 4.8 import. Independently re-ran all required tests on these recovered bytes:

- `CITY_PLANNING_UI_QA` 69/69 (actual compact click, ring geometry, camera framing, camp80m inside/220m outside, original overlays and owner snapshot invariance).
- `COLONY_BUILD_QA` 306/306 (existing site/category/legacy ranges).
- `BUILD_CARD_TRUTH_QA` 66/66; `CITY_STOCK_REFRESH_CACHE_QA` 43/43; `VIRTUAL_GAME_ENTRY_QA` 210/210.
- Actual complete playability report 17,192/17,192, unchanged 859 operational /1,505 reference construction, 761 executable recipes, 868 resource routes, 634 abstract source witnesses. All six runs total 17,886 checks.
- All directly checked focused logs have zero script diagnostics or assertion failures. No new asset, source route, save/stock/economic change or physical Android claim.
