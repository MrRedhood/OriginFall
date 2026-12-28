# Available Recipes (documented routes)

Scanned: 2026-12-28, main branch.

This file lists only the recipe routes that the repo documents as authored and tested. It is **not** the full game catalog. The full catalog is in `world_generation/data/production_catalog.json` (documented as 476 recipes). See `RECIPE_INVENTORY.md` section 5.

All quantities are abstract game stock units and in-game hours, not real-world amounts or instructions.

## Manual craft (12) — `world_generation/MANUAL_CRAFT_RECIPES.md`

| Route ID | Input → output | Loss | Station | Hours / person-hours |
|---|---|---:|---|---:|
| sort_whole_reed_culms | 10 common_reed → 7 common_reed_culm + 2 common_reed_leaves | 1 | Communal Fire Hearth (BLD-000031) | 4 / 5 |
| trim_willow_branch_bark | 10 willow_branch → 6 willow_twig + 2 willow_bark_strips | 2 | Communal Fire Hearth | 4 / 4 |
| split_oak_log_recover_bark | 10 oak_log → 6 green_firewood + 2 oak_bark | 2 | Primitive Wood Splitting Yard (BLD-000133) | 4 / 6 |
| split_birch_log_recover_bark | 10 birch_log → 6 green_firewood + 2 birch_bark | 2 | Primitive Wood Splitting Yard | 4 / 6 |
| dry_firewood_hearth_small | 10 green_firewood → 5 dry_firewood | 5 | Communal Fire Hearth | 36 / 4 |
| hand_sort_andesite_rough_block | 10 andesite → 6 andesite_rough_block | 4 | Communal Fire Hearth | 6 / 10 |
| hand_sort_rhyolite_rough_block | 10 rhyolite → 6 rhyolite_rough_block | 4 | Communal Fire Hearth | 6 / 10 |
| hand_sort_pumice_rough_block | 10 pumice → 6 pumice_rough_block | 4 | Communal Fire Hearth | 6 / 10 |
| hand_sort_scoria_rough_block | 10 scoria → 6 scoria_rough_block | 4 | Communal Fire Hearth | 6 / 10 |
| hand_sort_tuff_rough_block | 10 tuff → 6 tuff_rough_block | 4 | Communal Fire Hearth | 6 / 10 |
| hand_sort_pumice_gravel | 10 pumice → 7 pumice_gravel | 3 | Communal Fire Hearth | 5 / 8 |
| hand_sort_scoria_gravel | 10 scoria → 7 scoria_gravel | 3 | Communal Fire Hearth | 5 / 8 |

## Early civilian (4) — `world_generation/EARLY_RECIPE_ROUTES.md`

| Route ID | Input → output | Loss | Station and requirement | Hours / person-hours |
|---|---|---:|---|---:|
| reed_fiber_from_whole_reed | 10 common_reed → 5 common_reed_fiber | 5 | Communal Fire Hearth; fiber.prepare; Stone Age | 3 / 4 |
| split_willow_twig | 10 willow_twig → 8 green_firewood | 2 | Primitive Wood Splitting Yard; wood.basic; Stone Age | 2 / 3 |
| dry_crabapple | 10 crabapple → 5 dried_fruit | 5 | Herbal Drying House (BLD-000116); food.preserve; **Neolithic** | 12 / 3 |
| dry_rose_hip | 10 rose_hip → 5 dried_fruit | 5 | Herbal Drying House; food.preserve; **Neolithic** | 12 / 3 |

## Notes

- Manual routes allow up to two workers.
- Whole reed, reed culm and direct fiber share one finite standing reed pool.
- The four Neolithic and food routes are not usable in the Stone Age until food preservation is available.
- Recipes in the full catalog that use stations whose utilities are not yet built are not available in play, even if they are in the catalog.
