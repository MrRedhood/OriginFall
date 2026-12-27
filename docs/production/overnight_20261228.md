# OriginFall — overnight development, 27–28 December 2026

Baseline private main: 6d4e3966179523030f5bfd2c68b10fae6f7a8923. Deadline: 06:00 IST (2026-12-28 00:30 UTC). Authorized by Aman: improve old and new nonhuman assets (realistic, anatomically credible detail, not cartoon); fill modern/advanced era and supporting civilian gaps; working in-game recipe and profile/inspection UI; advance any gameplay systems independent of OriginAI. No OriginAI repository changes/integration. No interiors, including caves. Sims use elapsed game dates, not real-world waiting. Preserve exact planet geography and canonical founders. Do not infer physical FPS from headless tests.

## Work ledger (initial status: in progress; not a completion report)

| Workstream | Deliverable and acceptance |
|---|---|
| Wild adult art | Actual before/after render, anatomically credible silhouette and valid skinning/animation, stable IDs, Blender editable files and mobile LODs imported in Godot. |
| Domestic adult art | Realistic poultry/livestock/working animal anatomy and motion; no duplicate or broken asset IDs. |
| Juvenile art | Correct juvenile proportions, textures and deformation; genuine juvenile age-stage GLBs, measured motion and visual evidence. |
| Advanced supporting assets | Check actual completed primary IDs; add meaningful civilian modern/future materials and props tied to catalog/recipes; mark validated primaries only. |
| Recipes | Canonical exact ID inputs/outputs, player-visible description and recipe details, transactional finite stock, time, station, tech gates and persistence tests. |
| Construction | Validated offscreen site/stock/stages, actual existing exterior GLB, save/load and cancellation; player-facing controls without NPC mind control. |
| Asset profiles | Tap visible animal/plant/resource/building to open source-linked profile with name, description, habitat/find method, uses, current condition and relevant recipes; unknowns labeled. |
| Integration and QA | Actual user-facing Godot scene, bounded rendering/streaming, regression tests, Android build where available; no physical phone performance claims. |

## Verification receipts

This ledger starts at the baseline above. All work listed is pending until a later entry links the actual committed code/art and test evidence. At cutoff report completed, partial, blocked, exact primary counts vs variants and limitations.

### Verified progress — asset inspection and production
- Initial profile registry: 3,946 checked primary IDs + 20 dedicated juvenile visuals = 3,966 records; 1,910 source-specific building/site profiles, 156 base animals and 293 plant/crop lifecycle profiles; 49 lazy groups, <=3 cached. Actual Godot preview click opens Acorn profile. 4,031 checks; no failed checks in the final run. See `world_generation/ASSET_PROFILES.md` and `verification/overnight/asset_profiles.txt`.
- Independent production: 2,368 canonical resources, 364 exact ID game recipes across all 11 eras, 268 outputs, 228 external leaf inputs, 19 unresolved raw candidates omitted, no dependency cycles. Actual exhaustive recipe fixtures and bounded ledger tests pass. This verified local core is not yet connected to construction or canonical player stock; that work continues. See `world_generation/PRODUCTION.md` and verification receipts. No physical device claim.

### Verified progress — realistic marine animals and supporting stock
- 10 wild marine FAU adults refined in existing pack, unchanged canonical IDs/rig bind matrices and clip names. Actual Blender reopened 50 meshes; sampled pose max stretch 1.119; actual Godot mobile/HQ 140 action-motion tests and 80 explicit fallback tests; no failures. R0 1,278–1,492 triangles; R1 ≤460; R2 ≤184; optional HQ separate. Before/after and LOD render receipts in `assets/qa/wildlife_aquatic_037_001_realistic_*`. This is a revision, not +10 primary IDs.
- 33 original civilian modern/future/material stock primaries (APE-000001–000033), 99 checked mobile LOD nodes, actual reopen/import, zero degenerate triangles, R0 192–1,288, one material, no textures. All checked and indexed; 3,979 primary assets +20 age variants. 33 new profiles with actual canonical resource linkage or explicit unresolved name-only reference. No claim of machinery operation or Android phone FPS.
