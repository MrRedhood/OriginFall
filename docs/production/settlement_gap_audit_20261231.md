# OriginFall · Settlement systems gap audit

31 December 2026 · Baseline `64b6155` · Independent Godot city builder

This supplements the [19-section project review](settlement_systems_20261231.md). It compares the supplied checklist with published PC patch notes, guides and player reports. No live playthrough of the reference game or test of its mobile edition was performed. Patch dates matter, especially for temporary content. The suggested game rules below are OriginFall design choices.

## Beyond the supplied checklist

| Evidence omitted or only briefly covered | Source | OriginFall decision or open verification |
|---|---|---|
| Transactions affect production and consumption statistics | [Stable notes, 5 April 2023](https://store.steampowered.com/news/posts/?enddate=1680747593&feed=steam_community_announcements) | Added lifetime bought, sold and net coin per good. Keep imports distinguishable from local production. Full warehouse, production and consumption charts remain open. |
| Fuel deliveries can stop where working district heating covers homes | [Same stable notes](https://store.steampowered.com/news/posts/?enddate=1680747593&feed=steam_community_announcements) | Open. Check actual daily heating service before suppressing delivery. Test recovery after a fuel outage. |
| Limited-time festivals combine venue activity, local events, food recipes and stress relief | [Publisher announcements, January and March 2025](https://steamcommunity.com/app/1509510/announcements/) | The referenced event ended in March. Added original recurring gatherings with attendance-based wellbeing. Special recipes remain open. |
| Temporary defensive walls delay approaching threats | [19 July 2024 notes](https://steamcommunity.com/app/1509510/announcements/) | Deferred. Requires breach states and path recalculation around intact sections. |
| Captured dangerous wildlife supports a dedicated ranch with happiness effects | [19 July 2024 notes](https://steamcommunity.com/app/1509510/announcements/) | Open. A wildlife refuge would need distinct containment and keeper rules. Existing herd pens alone do not cover this. |
| Earthquake protection can wear down over repeated impacts | [10 July 2024 notes](https://steamcommunity.com/app/1509510/announcements/) | Open. Track protection separately from building integrity. |
| Cleared hostile camps have a multiyear return delay | [10 July 2024 notes](https://steamcommunity.com/app/1509510/announcements/) | Deferred. Preserve regional cooldowns across saves. |
| Training certificates affect later recruitment order and time | [24 June 2024 notes](https://steamcommunity.com/app/1509510/announcements/) | Deferred. A repeat trainee should retain a verified record through job changes. |
| Threats can begin farther from town, with a grace period for early years | [June 2024 announcements](https://steamcommunity.com/app/1509510/announcements/) | Deferred. Test safe starts independently from population scaling. |
| Item-specific consumption restrictions and priorities | [Official bandage adjustment](https://steamcommunity.com/app/1509510/announcements/) and [player explanation](https://steamcommunity.com/app/1509510/discussions/0/3123802224169880389/) | Partial. OriginFall has ration priority, pen staple protection and input reserves. General household item controls remain open. |
| Repeat production stops at chosen stock limits | [Player guide](https://steamcommunity.com/sharedfiles/filedetails/?id=2628568549) | Existing production_quota.gd counts owned and incoming goods separately and supports preserving a recipe input. Verify coverage per industry. |
| Minimum retained quantities for shipments | [Player review reporting problems with protection](https://steamcommunity.com/app/1509510?l=french) | Added a per-sale floor checked at confirmation. Persistent shipping policies remain open. The review is evidence of a player need, not proof of reliable behavior. |
| Home and workplace distance affects satisfaction | [Player housing discussion](https://steamcommunity.com/app/1509510/discussions/0/603034778380308730/) | Unverified player observation. OriginFall needs dwelling assignments before it can measure resident commutes. |

## Current playable changes

- At a trade site select a material, quantity and minimum stock to retain. Review and confirm. This protects that sale only. One merchant spans yards, warehouses and delivery terminals. The limit is checked against available units again before settlement.
- Successful sales on 0, 2, 5, 10 and 20 distinct game days set merchant levels 1–5. Splitting sales cannot accelerate progress. Purchase savings equal floor(units × (level − 1) / 10) OriginCoin. This reduces the markup and never raises the resale price. Past full-price trades remain readable. No new faction, free stock or credit source is implied.
- When manually sowing a general field, choose one available manure type. The cost is one unit per ten tiles rounded up. A 20% grain or primary yield bonus rounds down before weather loss. The choice is unavailable when it would yield less than one extra unit. Straw receives no bonus. Paddies, specialist plots and automatic sowing remain unchanged.
- Active growing fields use the local climate to warn about impending damage over three days. The panel shows the projected loss and the journal warns before a new severe streak. This feature covers crop weather, not settlement-wide disaster response.
- First Furrow, Summer Gathering and Harvest Lights run on days 1–3 of March, August and November. A resident who actually visits an eligible venue gains one extra point of relief, subject to daily caps. Occupied residents, patients and venue seat limits still apply.
- The Needs card identifies active adult winter and summer garments expiring within 30 days and compares replacement needs with available stock. Stocks are neither reserved nor automatically fabricated. Equipment beyond these garments remains open.

## Verification and remaining work

The 400-tile wheat test used 400 planting units and a controlled stock fixture. A dose of 39 failed without spending seeds. A dose of 40 produced 1,152 grain and 320 straw under 20% weather loss. An ordinary field yielded 960 grain under the same loss. Independent livestock testing ran 600 game days with six pens. These separate tests do not establish a single continuous ranch-to-field playthrough.

A trade regression split two sales on the second selling day, reached level 2 and paid 19 instead of 20 for ten units. The restored balances were 1 and 11,999 OriginCoin. A session test checked a 12 km terminal delivery. Leisure tests checked visit limits and replay. Thermal tests checked exact service boundaries and read-only projections.

Priority gaps include household slots and immigration, worker replacement by distance, footwear and tools, epidemic and emergency response, spatial field bonuses, livestock surplus processing, weight-based logistics, partner-specific routes, governance, tourism and optional defense. Physical 3 GB Android frame times, memory and touch usability require device verification.
