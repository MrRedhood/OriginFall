# OriginFall – morning reference-plan closure, 1 January 2027

## Functional additions

Four **existing** historical exterior IDs now have real owner-backed gameplay against the same construction catalog records (no new definition IDs, recipes, model packages, thumbnails or source-file deletions).

| Existing ID | Effective capability | Original R0/R1/R2 triangles | Limits |
|---|---|---:|---|
| PBL-000076 | Manual finished-pottery custody | 432/212/68 | 250 total abstract units; 50 per lot; clay_pot, civilian_stock_clay_cooking_pot, civilian_stock_clay_griddle, civilian_stock_clay_water_jar |
| PBL-000086 | Manual winter-garment custody | 256/160/112 | 250/50; apparel_scraped_fur_winter_cloak and apparel_fur_lined_sleeping_mantle; both remain individually Bronze Age recipes |
| PBL-000090 | Manual rope-stock custody | 248/176/92 | 250/50; hemp_rope and rawhide_cord only; nets not claimed |
| PBL-000088 | Real manual linen tailoring | 212/116/80 | Exact canonical BLD-000421 recipes: linen shirt, woven loincloth, breathable summer outfit; existing fiber.weave method, actual named craftsmen, existing consumed input ledger |

All four retain their original Neolithic Industry family_1_industry gate and fixed 10 × 8 tile reserve. The three historical stage bills remain unchanged: 18 cobble; 12 oak logs; 6 alluvial clay + 12 reed thatch; 78 crew-hours total. All construction materials and exact goods/recipe inputs have pre-existing abstract source-chain witnesses. This does not guarantee stock quantities or local availability.

Linen tailoring reuses the existing recipe IDs and workstation, adding a genuine alternative physical workplace — **not** three new recipes. The exact recipe bills are preserved:

- prepare_apparel_linen_shirt: 6 linen cloth + 2 flax yarn → 1 shirt (minimum 6 h, 5 crew-hours, loss 7).
- prepare_apparel_early_woven_loincloth: 4 linen cloth + 1 flax yarn → 1 loincloth (minimum 4 h, 3 crew-hours, loss 4).
- prepare_apparel_breathable_summer_outfit: 6 linen cloth + 2 flax yarn → 1 summer outfit (minimum 6 h, 5 crew-hours, loss 7).

The real existing production craftsman can display Tailor craftsman specialty only for actual job/recipe/physical-instance evidence. There are no extra automatic retail sales, trade revenue, equipment benefits at these shops, garment manufacturing at custody sites, tailoring repair, net manufacture, carrier access or material creation. No new tax or fees.

## Original visual and memory scope

All four original visual identities use exact approved R0/R1/R2 authored nodes within the historical site envelopes. They share the already-exported `Priority_Retail_004.glb` pack (1,256,544 bytes, SHA256 `066e5f4bb0cb07fe929199a9de5a983a2f2a2664aac38babc66a8807bde996ca`). Total additional GLB/thumbnail bytes: **0**. The original rendered `exteriors` atlas cells are already staged. Only exact authorized nodes are admitted to the lazy pack cache: 18 developer nodes (original starter market + original cobbler + four new admitted assets), 15 compact nodes (cobbler remains developer-only). No original or archive file changed. The existing bounded pack/cache and LOD renderer remain in use; physical phone RAM/thermal/FPS not measured here.

## Save and gameplay integrity

Read-only asset/profile/catalog UI now reports real manual roles rather than stale generic `No production or service effects`. Old historical empty shells without the paid gate still load inert; they gain neither stock custody nor tailoring entitlement. New storage receipt histories (active or released) and incoming filters without verified old paid research are rejected atomically. New tailoring jobs require actual accepted placement entitlement, correct method/gate, paid completed construction and recipe station binding; corrupted active job saves are rejected atomically. No historical catalog fingerprint is rewritten. Verified 3 actual paid stores, physical compact stock actions, exact full replay returning 15 owned units, and real physical tailoring job starts with 3 completed garments and 6 named craft shifts. Headless physical UI injection used 640×320 controls preserving the 48 px target. Separate developer/compact policies tested, not an Android physical-device certification.

## Verified local Godot 4.8 receipts

- `AUXILIARY_STORAGE_QA checks=225 failures=0 activated_sites=8 actual_hub_cargo=8`
- `AUX_ASSET_GUIDE_QA checks=143 failures=0`
- `AUX_SUPPLY_SHOPS_SESSION_QA checks=151 failures=0 shops=3 owned_stock_released=15 compact=false`
- `AUX_SUPPLY_SHOPS_SESSION_QA checks=152 failures=0 shops=3 owned_stock_released=15 compact=true`
- `TAILOR_WORKSHOP_SESSION_QA checks=86 failures=0 completed=3 actual_craft_shifts=6 compact=false`
- `TAILOR_WORKSHOP_SESSION_QA checks=87 failures=0 completed=3 actual_craft_shifts=6 compact=true`
- `STARTER_MARKET_QA checks=454 failures=0 day=4 deposited=10 released=10`
- `COBBLER_WORKSHOP_QA checks=87 failures=0 day=146 residents=30 clogs=1`
- `CITY_LEGACY_MIGRATION_QA checks=1833 failures=0` (six authentic historical save receipts, after both cohorts)
- `COMPLETE_ASSET_GUIDE_QA checks=13910 failures=0 profiles=4275 citizens=138`

Exact changes expected in compiler classification from this work alone: +4 operational plans and –4 reference-only (from 869/1504 to 873/1500 developer; from 861/1505 to 865/1501 compact). Overall construction definition totals remain 2373/2366 respectively. This is separate from source-root closure or other concurrent agent improvements. Main integration and full combined CI remain root-owned.
