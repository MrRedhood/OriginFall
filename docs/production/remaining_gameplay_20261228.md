# December 28 continuation: independent gameplay and realistic visuals

Aman requested additional playable systems, recipes, and realistic detailed planet graphics while OriginAI remains a separate project. This ledger records verified OriginFall changes and outstanding limits; it does not imply full game completion.

## Core22: finite materials, manual recipes, save integrity

Verified from private main `4e6c78b096895f41eb119efd118e15eca5d7bbc8`, Core21 runtime `b8d58a9869c7eee74eb66289966b12f1f43f7a25`. Reconstructed 434 exact tracked source/data files and 195 exact runtime art references (178 GLB packs, 17 icon atlases) from the immutable repository, with zero hash recovery failures. Staging uses exact manifest-bound art. Fixed a stale adult animal pack limit in the staging tool (actual 80 adult + 32 dedicated young packs =112), not a weakened arbitrary maximum; exact paths and SHA checks remain mandatory.

- Added 12 abstract manual resource transformation recipes, total 476 (+12), 339 distinct products (+7), 96 Stone Age recipe records, 472 of 476 station associations. The exact previous 2,368 resources remain unchanged. Four older compatibility ancestors retained (364/457/461/464 recipes). Actual UI/stock route fixtures pass: manual craft 178/178, finite caldera crafting 192/192 with 70 raw units →44 products +26 recorded loss. Uses actual gathered reed, pine, willow, hearth/yard work and finite raw stock; no imaginary starting inventory.
- Five finite canonical surface materials from actual suitable caldera sites: andesite, pumice, rhyolite, scoria, tuff. 162/162 new checks, actual source profile and day/quota/depletion/restore. Never renews exhaustible stock; named metal deposits remain read-only rather than falsely claiming full mining.
- Rejected forged resident carcass/death/capacity records before live restoration. Narrow regression initially caught eight malformed snapshots accepted by old code, then 27/27 tests passed, legacy/archive valid state preserved. No new animal harvesting behavior in this first checkpoint.
- Static optimistic early resource dependency graph now finds 35/96 Stone Age recipe routes (was 23/84); 61 remain outside closure. This is a graph reachability upper bound, not proof that all quantities, climate, distance or production time are playable. See `world_generation/verification/overnight/stone_age_access_core22/`.

**Exact full host gate passed 115/115**, 651 verified source/evidence files, all 116 import/test log byte counts and hashes independently matched. Godot 4.8 Linux fresh import 105.599s, summed suite 679.913s, runner self-tests 7/7. No missing/unclassified/failed tests. Raw summary SHA-256 `b4a3f599ae8f2fd13994dcd7eceb5e030077870c6a196fe87e7dddb6c803a93b`; input manifest SHA-256 `99a0c44b473a379e33941263014d58734358efd7fb17088b1c00f6d5c5874255`. Evidence: `world_generation/verification/overnight/core22_full_regression.json` and `core22_full_inputs.json`. This is host suite proof, not a new Android APK or physical FPS measurement.

## Next independently verified slices pending combined publication

- Actual harvested hazelnut planting and maturity using in-game time, finite owner/receipt persistence; eligible finite native wildlife carcass recovery via player profile and shared source stock; unified combined save/load.
- Realistic stratified terrain PBR surface, bounded higher-detail nearby geometry, condition-driven precipitation, scalable depth fog/color grading/glow and analytic water reflections. True planar scene-geometry reflection and native volumetric fog remain distinct harder requirements; do not label approximations as completed true features.
- Android export and physical performance require distinct evidence. Keep previous API24/GLES3 Compatibility low-end path and private main-only repository policy. No OriginAI modifications or public release.
