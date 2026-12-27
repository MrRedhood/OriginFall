# Developer geography atlas (read-only)

## Scope and status

Implemented a mobile-oriented, paged developer explorer for the **existing seed-generated named feature registry**. It reads the current `OriginFallPlanet.features` and actual `OriginFallPlanet.atlas` / environment province data. It does not generate a second world, invent feature names, reveal player-discovered knowledge, grant resource stock, mutate a deposit, start pathfinding, or move the player. It loads no feature scene or 3D asset.

The reference registry contains exactly 24,836 named features:

| Category | Count |
|---|---:|
| Oceans | 3 |
| Mountains | 325 |
| Rivers | 653 |
| Lakes | 884 |
| Forests | 5,683 |
| Deposits | 7,894 |
| Caves | 3,452 |
| Rocks | 5,942 |

Names and IDs follow the authoritative arrays in this order. The ocean's source ID is the integer 1–3; OCN-0001–0003 are explicitly **UI locator keys only**, not new canonical feature IDs.

## Source and integration contract

- `planet_atlas_catalog.gd`: pure read-only catalog adapter. Bind an already generated world with `bind_world(world)`, then use `begin_query(text, category)`, `scan_step(query, budget, optionalUIUsec)`, `page(query, pageIndex, pageSize)`, `detail(key)`, `locate(key, expectedRevision)`.
- `game/scripts/planet_atlas_panel.gd`: standalone Godot Control (right-hand panel in the existing 960×600 logical viewport). Add it below the world UI canvas; it hides by default. Call `panel.bind_world(world)` after successful world creation, and whenever the active world instance changes. Use `panel.open_atlas()` / `panel.close_atlas()`; connect `atlas_closed` if the host needs to update its button state.
- The panel emits **`locate_requested(feature_key:String, latitude_radians:float, longitude_radians:float, world_seed:int)`**. These coordinates are double-precision scalar radians, just as the existing globe jump uses. The host must reject stale seed or busy world-generation requests, hide conflicting developer panels/maps, and optionally call its existing _jump. The atlas itself never changes the camera nor simulates teleportation.
- `panel.bind_world(new_world)` invalidates pending search state and old selected feature immediately. Do not reuse an old catalog on a newly generated world.

The owning preview may connect like this (adapt its actual busy checks and panel layout):

```gdscript
var atlas_panel=preload("res://game/scripts/planet_atlas_panel.gd").new()
ui_root.add_child(atlas_panel)
atlas_panel.bind_world(world)
atlas_panel.locate_requested.connect(func(_key:String, lat:float, lon:float, seed:int):
    if worker != null or seed != world.world_seed:
        return
    atlas_panel.close_atlas()
    _jump(lat,lon)
)
```

**Developer-only access:** Place the entry point in a clearly labeled developer/debug atlas. A future fog-of-war/player discovery atlas must receive an authoritative visibility adapter and filter by actual known/allowed feature identifiers *before* producing names, locations, counts, details, or route requests. Do not expose this full registry in a player discovery view by relabeling the developer panel.

## Location conventions and real known details

- Mountains, lakes, deposits, caves and rocks expose the actual stored latitude/longitude and source cell. Map requests retain full source doubles; display shows both named degrees and radians.
- Forests expose registered habitat type, region area and region cell count; navigation uses the first actual registered forest cell (not an invented centroid).
- Rivers expose actual headwater width, source cell, mouth cell, registered path cell count and destination ocean name. Headwater/mouth coordinates derive from the actual atlas cell centers. The UI does not invent a surveyed physical river length.
- Oceans expose exact registered basin area and a representative actual interior atlas cell; a sparse grid probe finds a real basin member, with exact fallback if necessary. This is explicitly not an estimated centroid or geographic center.
- The selected cell's authoritative base biome, elevation, temperature and moisture, plus actual versioned environment province and regional soil, are shown as **regional atlas context**, not the exact micro-habitat of every point in a feature.
- Lakes show fresh/saline status, nominal radius and surface height; deposits show type, geology, grade and depth but no quantity/available stock or extraction permission; caves show exterior-only entrance width and bearing; rocks and mountains show recorded height/radius.
- No terrain parcels, species inventory, production recipes, real-world extraction processes or player abilities are created by this view.

## Mobile work limits

The catalog binds existing array references without duplicating the full 24,836-record registry. An unfiltered category uses a virtual contiguous range and zero match array. Text search scans records in deterministic order; max 80 input characters, 6 tokens, at most 768 records per direct scan call. Actual panel uses **256 records or a soft 3 ms presentation-time guard**, checked every 16 records, per frame, with 200 ms text debounce. The wall clock only yields presentation work; matching results and order are identical for all permitted work budgets. No private game simulation time or RNG is touched.

At most 24 results per page (default 20), one ItemList with only visible-page data, and one detail view. Matching indices use a packed integer array with theoretical maximum 99,344 bytes for 24,836 indices; this is not a measured process memory total. Bounded input, stale revision rejection and malformed caller-owned query checks prevent arbitrary indexing or partial search results. The actual 960×600 logical viewport uses a 432×448 panel and 44px minimum controls; narrow viewports adapt width. This desktop/headless evidence does not certify performance on physical 3 GB Android hardware.

## Verification

Run in the actual `world_generation` Godot project with its current source data:

```sh
godot --headless --path . -s tests/verify_planet_atlas.gd
godot --headless --path . -s tests/benchmark_planet_atlas.gd
```

Tested actual reference and newly generated seed 1234567, full registry name/ID digests, exact independent reference export digest, all category totals and paging bounds, real summit/river/forest/ocean/deposit/cave/rock fields and cell routing, no fake stock, invalid IDs, malformed query and stale state rejection, case-insensitive name/type/geology searches, different work-budget equivalence, unmodified registry after queries, and actual UI buttons/list/detail/locate signal on Godot. The integration owner still must connect the panel in the assembled preview and test the existing camera/map jump path. No physical Android runtime benchmark claimed.

### Actual final host results

Godot 4.8 headless: **78,196 assertions, zero failures**, 20.821 seconds including reference and full new seed generation and all name checks. Reference names/IDs digest: `b7886e16474389b3ef54d3630ed58892852770dc94515af203a6e8dc964cdfb9`. New seed 1234567 digest: `8fb407fc65660c7b4d0a6508316e443cceaa7c77bdbda270d53324d809935c2e`.

Host microbenchmark (separate run, concurrent development workload):

- Catalog bind: 46 µs without copying all records.
- Three actual ocean representative lookups: 0.750, 1.491, 0.463 ms.
- Six full-catalog queries: 136–233 ms total CPU wall interval accumulated across 98–104 bounded chunks. Median per chunk 1.302–1.520 ms, p95 1.941–6.824 ms; max 22.768 ms. The 3 ms presentation guard is soft, not a hard real-time promise; host scheduling can exceed it.
- Returned 24-row page preparation: 0.058–0.215 ms.
- Actual results: peak 325, deposit 7,894, forest 5,683, mardell 7, salt lake 542, nonexistent-text 0.
- Reference viewport proof: 960×600, actual panel rect (516,140) 432×448, list rect (529,376) 406×151. All actual checked navigation touch targets at least 44 logical pixels.

See the raw final QA log and machine-readable host benchmark JSON. These are host evidence only, not physical Android frame-rate claims.
