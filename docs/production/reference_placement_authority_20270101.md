# Reference-only placement authority audit — 2027-01-01

Scope: normal independent V2 player placement in developer and compact V1 content tiers, not lower-level trusted/test/archived construction APIs. Audited local immutable runtime 73de303 (published equivalent pending parent confirmation). Twelve exact authority/data files matched that immutable tree byte-for-byte: independent_session, building_construction, construction_panel, build_catalog, recipe_book_panel, asset_profiles, city_playability, city_blueprint_planner, world_menu_controller, planet_preview, building_definitions, production_catalog. Test used Godot 4.8 host, actual seeded 1,500 km world, genuine founder camp/research owner, actual UI at 640×320 host viewport. Rendered card source import sidecars were reused only when source bytes matched. No gameplay files modified.

## Findings

Historical `BLD-000153` is an expanded reference-only shell, absent from the historical base building definition list. The lower construction owner deliberately preserves its historical construction definition; `Construction.place` can accept a paid exterior site under valid legacy era/tech/site rules. The independent raw `command(action=place)` also does not itself recompute the playability classification: it enforces research/era/tech/site/current-day checks and calls the lower owner. Neither backend API constitutes proof of a normal player placement route. Existing saved shells/legacy fixture compatibility are unchanged; this audit does not claim direct APIs cannot construct them.

Normal new worlds from `world_menu_controller._start_world` always request the virtual map. Both ordinary V2 content tiers instantiate a real research owner. Deliberately older no-research archived worlds and controlled development fixtures are outside this V2 admission guarantee and retain their historical behavior.

- Build catalog: owner classification labels exact ID reference-only, excludes it from default 47 starters, shows it in All Plans as View only. The actual disabled physical preview and forced stale callback cannot emit a request. Explicit construction-desk selection still filters the reference before selecting its ID.
- Guide: exact profile is reference, no admitted related alias, and no visible build action; stale signal emits nothing. A legitimate alias, if present elsewhere, must be a distinct owner-admitted plan, not the original reference.
- District blueprint: exact valid-footprint reference layout is rejected during quote validation before placement.
- Valid starter BLD-000031 still enters exact site review by physical click; preview does not place, consume stock or mutate research. Prior independent current build-category regression passed 364/364 with real paid hearth and elapsed labor, proving valid normal construction remains available.

## Reproducible verification

Copy `verify_reference_route.gd` to `world_generation/game/tests/`, use actual imported developer source stage and run:

```sh
godot --headless --path world_generation -s res://game/tests/verify_reference_route.gd
```

The test opens actual developer and compact V1 content tier owners in one run; prefer developer test staging so no required reference UI gallery is accidentally stripped by compact export packaging. It tests host UI, not a physical Android phone.

Final marker: `REFERENCE_ROUTE_QA checks=31 failures=0`. No ERROR or SCRIPT ERROR diagnostics in final log; exact developer and compact UI, no owner/stock/research mutation. No runtime patch recommended: genuine normal V2 user-facing placement exploit not reproduced. No new playable plan, recipe, resource, model or remote ref.

## Root current source recheck
The former BLD-000153 reference now has an explicit related paid BLD-930011 alias in a separate pending source, so the exact negative regression uses staged but still unsupported PBL-000160 disaster shelter instead. Actual root developer import with both content-tier owner settings: REFERENCE_ROUTE_QA checks=31 failures=0 and no diagnostic errors. Registered in strict independent developer stage, deliberately not asserting stripped V1 source art availability; both actual V2 owner scopes are exercised internally. Normal user paths accurately reject reference-only, controlled lower API/old-shell compatibility left unchanged.
