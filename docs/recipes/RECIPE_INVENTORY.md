# OriginFall Recipe Inventory

Scanned: 2026-12-28, repository `MrRedhood/OriginFall` at main.

**Marking rule:** a recipe or product is only ✅ once it is authored in the catalog, tested in the game, and its station and workers exist in play. Anything listed here without a ✅ is a gap or a proposal, not a working recipe.

## 1. Where recipes are defined

| Source | What it holds | Status |
|---|---|---|
| `world_generation/data/production_catalog.json` (1.2 MB) | Authoritative recipe catalog. Documented as 476 recipes, 339 products, 11 eras. | Contents not enumerated in this scan (file too large to read here). See section 5. |
| `world_generation/data/production_compatibility.json` | Pinned historical digests for older saves. | Must be updated with any catalog change. |
| `world_generation/production_catalog.gd` | Read-only catalog loader and validator. | Code. |
| `world_generation/production_engine.gd` | Job, reservation and stock runtime. | Code. |
| `world_generation/MANUAL_CRAFT_RECIPES.md` | 12 manual routes added to the catalog. | Documented and tested in Godot. |
| `world_generation/EARLY_RECIPE_ROUTES.md` | 4 early civilian routes. | Documented and tested in Godot. |
| `world_generation/EARLY_FOOD_RECIPE_GAPS.md` | Food gap audit. | Documents what is missing. |
| `world_generation/PRODUCTION.md` | Production design and API. | Design. |

## 2. Recipes documented as available (manual and early routes)

These are the routes whose documents state they are authored and tested. The full list of 16 is in `docs/recipes/AVAILABLE_RECIPES.md`.

- **Manual craft, 12 routes** (`MANUAL_CRAFT_RECIPES.md`): reed, willow, oak and birch processing; dried firewood; hand-sorted volcanic rough block and gravel. Station: Communal Fire Hearth (BLD-000031) or Primitive Wood Splitting Yard (BLD-000133).
- **Early civilian, 4 routes** (`EARLY_RECIPE_ROUTES.md`): reed fiber, split willow twig, dried crabapple, dried rose hip. Stations: Communal Fire Hearth, Splitting Yard, Herbal Drying House (BLD-000116).

Documented totals: the 476-recipe catalog covers 11 eras and includes these routes. The 2 early Neolithic fruit-drying routes require `food.preserve`.

## 3. Not available, or only partly available

These are confirmed gaps from the repo's own documents.

| Gap | Evidence | Status |
|---|---|---|
| **No Stone Age processed food products** | `EARLY_FOOD_RECIPE_GAPS.md`: the catalog has zero Stone Age Food products. | Gap. |
| **Hazelnut has no recipe consumer** | Same document: raw stock only. | Gap. |
| **Deer meat and rabbit meat preservation need Neolithic food preservation** | Same document: `preserve_deer_meat`, `camp_preserve_deer_meat`, `camp_preserve_rabbit_meat` require Neolithic and `food.preserve`. | Blocked by era and technology. |
| **Baskets, mats, wooden hand tools, adobe** | `EARLY_RECIPE_ROUTES.md`: not canonical resource IDs in this dataset, so no recipes can use them. | Missing products. A design decision is needed to add them. |
| **96 station-dependent recipes unavailable** | `EARLY_RECIPE_ROUTES.md`: 97 service-blocked recipes across 28 station types; one felt recipe now has a local water service. The rest need their services implemented. | Blocked by utilities. |
| **Future cultivation and food processing** | `MANUAL_CRAFT_RECIPES.md`: needs canonical resource and authority support first. | Not implemented. |
| **Coconut husk** | `MANUAL_CRAFT_RECIPES.md`: edible coconut is not silently converted into husk stock. | Not implemented. |
| **Stone Age clothing and textiles** | `EARLY_RECIPE_ROUTES.md` says the catalog covers the canonical textile categories, but no specific Stone Age textile recipe is listed in the scanned routes. | Unverified. Needs checking in the catalog. |

## 4. Proposed additions (not authorized, not in the catalog)

Adding a recipe changes the catalog's digest and requires migration and pinned-compatibility updates, per `PRODUCTION.md` and the compatibility notes. None of these may be added until the owner approves the catalog change and someone can run the Godot verification.

| Proposed recipe | Needs | Blocker |
|---|---|---|
| Woven basket from willow twig | A canonical `basket` product | Product is not canonical. |
| Reed mat from thatch | A canonical `reed_mat` product | Product is not canonical. |
| Wooden hand tool from split timber | A canonical wooden tool product | Product is not canonical. |
| Adobe brick from clay and fiber | A canonical `adobe` product and a clay input | Product is not canonical. |
| Preserved fish or meat for Stone Age | A Stone Age food product, and an entitlement that does not depend on Neolithic | Food era and technology. |
| Hazelnut paste or flour | A canonical processed hazelnut product | Product is not canonical. |

Input and output IDs for any future recipe must match `docs/originfall_resource_catalog_cumulative.csv`. Nothing in this list has been checked against that file.

## 5. Why the full recipe list is not in this file

`production_catalog.json` is 1.2 MB. Reading it fully into this session is not practical, and I can't run a script on it from here. A complete list of all 476 recipes needs a small generator script run where the file can be read. Once that exists, the output belongs in `docs/recipes/AVAILABLE_RECIPES.md`.

## 6. Asset creation rules

The asset creation rules in `docs/production/asset_creation_and_diversity.md` cover visual assets only. They have no recipe checklist. The root file `new assets creation.md` (376 KB) was not read in full in this scan, so any missing items in it are not yet listed here.
