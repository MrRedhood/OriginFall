# OriginFall — player-test UX and simulation reference, 2 January 2027

Aman's updated brief follows his actual phone testing: a compact mobile
city builder, readable settlement map and citizens, a coherent survival clock,
direct construction, visible real goods/work, and one new verified universal APK.
Reference screenshots are **not** imported art. OriginFall retains its own
assets, original materials, music and UI graphics; mechanics are adapted to the
actual offline city owners and mobile budget rather than duplicating proprietary
code or pictures.

## Visual reference board (reviewed January 2)
| Gameplay screen | Reference | Adaptation / acceptance |
|---|---|---|
| Seasonal town HUD, buildings and tech tree | [Official Steam store screenshots](https://store.steampowered.com/app/1509510/Settlement_Survival/) | Clear landscape view, ivory/teal panels, compact top counters, left grouped stocks, bottom category icons, right contextual inspector; no internal asset IDs. |
| Mobile marketplace and construction | [Developer mobile roadmap screenshot](https://steamcommunity.com/ogg/1509510/announcements/detail/3326487114895871838) | Visible staged construction and resources, straightforward worker counts, storage inventories and grouped resource indicators. |
| Direct touch build, rotate and confirm | [Mobile gameplay review screenshots](https://www.pockettactics.com/settlement-survival/mobile) | Tapping unlocked card starts movable placement, Build performs normal paid job, explicit Cancel and rotation; no separate player-facing Plan mode. |
| New-game setup with scene backdrop | [Developer announcement archive](https://steamcommunity.com/app/1509510/allnews/) | Full-bleed original OriginFall city artwork, title and lightweight seasonal effects; seed/difficulty/climate/terrain configuration, real water-filled progress while preparing actual map. |
| Building and occupant inspector, categorized illustrated build cards | [Official patch screenshot](https://steamcommunity.com/ogg/1509510/announcements/detail/3558431917740462539/) | Small original building previews and readable homes, named residents, work and current inventory. Keep canonical references internal; do not present arbitrary IDs as player data. |
| Storage grouping and item filters | [Storage UI reference](https://strategywiki.org/wiki/Settlement_Survival/Storage) | Explicit per-site stock and capacity, named real resources, incoming/outgoing transport and no duplicate settlement ownership. |
| Trade and caravan configuration | [Trade reference](https://strategywiki.org/wiki/Settlement_Survival/Trading_and_factions) | Keep actual OriginCoin buy/sell and finite cargo, not taxes or fake inventory. Trade and production use original city rules. |
| Living citizen work and follow | [GameStar screenshot gallery](https://www.gamestar.de/galerien/settlement_survival%2C136297.html) | Status symbols, named citizen follow and visible transport, no first-person mode; bounded lower-detail moving art. |
| Farming and animal fields, terrain and rivers | [Official Steam screenshots](https://store.steampowered.com/app/1509510/Settlement_Survival/) | Intelligible field/forest borders, readable rolling terrain, waterways and clean sky/horizon. No resculpting of the coordinates in historical saves. |

## Functional references
The developer's [March 2023 notes](https://store.steampowered.com/news/posts/?enddate=1678783196&feed=steam_community_announcements)
describe laborers moving selected goods from inventory. The community
[profession guide](https://strategywiki.org/wiki/Settlement_Survival/Professions)
describes gather/haul assistance by general laborers, construction workers
moving source materials before work and finite simultaneous construction slots.
The [storage guide](https://strategywiki.org/wiki/Settlement_Survival/Storage)
describes outbound transfer and inward supply stations with configured inventory.
These are design references; exact behavior in OriginFall must be demonstrated
by its own named worker, material/receipt, save and actual scene tests.

## New-build acceptance
- Fresh standalone map 500×500 km, bounded active 12×12 km, archived existing
  1000/1500 km saves continue with their own world identity and coordinates.
- Pause, 1×, 2×, 3×, 5× only. Calendar and presentation scale together; no hidden
  catch-up from loading/background or premature mortality despite sufficient provisions.
- 30 starting residents; normal work prioritized over idle time except genuine
  needs and specialized commitments. Build stages: clearance, source material
  pickup/transport, delivery, hammering, commissioned building. Construction
  must not consume unavailable goods or fabricate labor. New starter storage
  is created through actual paid work and stores real opening quantities.
- Incomplete site represented by original light architectural structure and
  actual progress indicator, finishing art appears only after completion.
- All UI stays usable at 640×320 and 1600×720; no developer IDs in normal
  descriptions; compact status symbols and inspection. Explicit actual world
  readiness before showing the map.
- Phase verification, no silent test bypass, direct standalone universal APK
  with four Android ABIs and API24 minimum; exact static/package evidence.
  Physical phone FPS/thermal performance still requires physical replay.
