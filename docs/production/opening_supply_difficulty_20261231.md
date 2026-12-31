# Opening supply difficulty — independent city builder

Baseline: main `1a6321f7e621da70658bb2398827b34ba26a305e`. This is an original, Banished-inspired opening reserve choice, not a separate geography, rules engine, monetization or population mode.

## Actual starting stocks

| Preset | River pebble | Oak branch | Willow twig | Oak leaf | Common reed fiber | Hazelnut | Rainwater |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Easy | 54 | 81 | 27 | 45 | 9 | 180 | 180 |
| Standard (default) | 36 | 54 | 18 | 30 | 6 | 90 | 90 |
| Hard | 27 | 40 | 13 | 22 | 4 | 60 | 60 |
| Extreme | 18 | 27 | 9 | 15 | 3 | 30 | 30 |

The existing new-world menu keeps its Start New action and offers an adjacent dropdown; the opening food/water quote updates immediately. Nondefault difficulty appears during camp placement and on the region status. Every preset keeps identical 30 canonical settlers (10 male, 20 female), a seeded 1,500 × 1,500 km map with the default 12 km window, existing survival/citizen/technology/trade rules, no opening OriginCoin, and one preflighted finite receipt for each opening resource. It cannot credit opening supplies twice. Subsequent construction, collection and economy are unchanged.

Standard writes the existing four-field camp save v1 without a difficulty field. Easy/Hard/Extreme write camp v2 with the validated difficulty ID; the save reader rejects unknown IDs, ambiguous v2 Standard, extra fields in legacy camps, and a difficulty whose seven original camp receipts disagree. The existing full owner validates the rest of the save. Native OriginAI and archived geographical scenarios remain unchanged.

## Verification

Using the legacy Android staged runtime content on Godot 4.8 (host/headless):

- `NEW_GAME_DIFFICULTY_QA checks=104 failures=0 profiles=4 settlers=30 hard_map_km=1500 window_km=12`. Actual owner founding/JSON restore all four profiles, forged profile rejection and duplicated-founding rejection, exact no-currency audit, compact 640 × 320 menu selection and dropdown touch spacing, real Extreme world placement, and checksummed save file restore.
- `PREMIUM MOBILE MENU checks=327 failures=0 native_requests=0 independent_requests=30`.
- `WORLD_SELECT_NAV checks=146 failures=0 launches=12`.
- `test_main_menu.gd` exit code 0 (legacy menu exact actions, signed seed, saved-world current/previous recovery, settings and Android Back/Exit behavior).

No new asset IDs or source assets were required. Physical Android touch/FPS and full CI remain separate verification. These profiles do not implement climate presets, varied population, administrative difficulty bonuses, alternate maps or disasters toggles.
