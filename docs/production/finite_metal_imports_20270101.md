# Finite external metal import closure (independent V2)

## Scope and constraints

The previous material route compiler showed five operational-effect construction plans with a missing exact acquisition witness. This change closes those five conditional gaps through the **existing shared finite external merchant**, not by inferring domestic ore deposits, adding a fictional refinery, silently converting another resource, or adding assets. The original construction bills and research gates are unchanged.

| Exact imported stock | One-time outside-player opening allotment | Base buy / sell price (OriginCoin) | Additional import access |
| --- | ---: | ---: | --- |
| cast_bronze | 12 | 4 / 3 | Bronze Age or later (day 20 and five completed non-route milestones), ordered metal currency research |
| aluminum_ingot | 48 | 4 / 3 | Modern or later (day 210 and 24 completed milestones), ordered digital currency research |

The allotments are abstract external merchant lots shared across all three existing eligible trade locations. They do not enter the communal stock owner until a real paid purchase. The existing merchant credit reserve and markup/reputation policy are unchanged. Buying cannot create OriginCoin, and the external merchant cannot passively replenish material, currency or holdings. Only a separately paid actual sale of already-owned stock can increase counterpart inventory. A purchase requires a completed maintained site, applicable site research, sufficient player-owned credits obtained from trading, the required era/currency research, local physical access and settled ordinary city calendar. The terminal additionally requires its existing real regional-arrival authorization.

The original 17 supported commodities' initial balances and prices remain unchanged. The 12 zero-opening-stock expanded types are still supplied by actual player sales only. Imports are visible in the trade desk once researched and available in the proper era; the resource guide shows their conditional, finite external acquisition route. The trade desk explicitly reports the opening lot cap and live merchant stock. No price, labor, construction fee, tax, or domestic manufacturing rule changed.

## Exact previously blocked construction requirements

| ID | Required imported units |
| --- | ---: |
| LGT-000011 | 2 cast_bronze |
| LGT-000019 | 1 cast_bronze |
| LGT-000022 | 2 cast_bronze |
| BLD-000928 | 18 aluminum_ingot |
| BLD-000929 | 18 aluminum_ingot |

The opening lots cover one unmodified authored bill for each of these five plans (5 bronze, 36 aluminum). Future copies/repairs may exhaust available stock. A completed research-lab shell retains its existing research-speed role and the previously explicit limitations on electrical supply, controlled environment and instrumentation. Imported aluminum is **not** evidence those systems or a domestic smelter are implemented.

## Save and provenance

Schema 1–3 histories stay byte-compatible. A history containing either added import uses schema 4; the partner opening balances are reconstructed from fixed policy plus exact chronological paid receipts. Storage and money owners retain their normal transaction and anti-duplicate proof. New histories must prove the import's historical construction milestone from consumed final-stage receipts, the minimum calendar date, purchased currency/site research on or before the transaction, and exact external material and money receipts. Old goods may coexist in schema 4, but an old schema cannot claim a new commodity. The validator rejects invented import balances, extra quantity, wrong resource, stale serials and unsupported earlier access. Existing saved player holdings are never overwritten or auto-credited.

The compiler records `finite_external_trade`, explicit opening quantities, required era/research/site and per-building `finite_external_material_requirements`. These are conditional **finite external** material-chain witnesses, not natural sources, unlimited availability, a domestic producer or a guarantee of sufficient money/capacity in any particular saved city. A legacy V1 mode has no new import route.

## Verification

* Compiler baseline from df0fef50092eb68cadf4e9e78bca077d39536caa: 852 operational-effect plans, 1,512 reference plans. 5 operational plans had missing routes; exactly two distinct missing material commodities.
* Isolated compiler after change: 852 operational-effect plans, 1,512 reference plans; 864 conditional/playable resources, 1,719 reference resources; 630 abstract source-chain witnesses; all five exact gaps closed (0 missing). 13,664/13,664 strict assertions; new source ledger digest is regenerated and reviewed separately.
* `verify_finite_metal_import_session.gd` normal seeded world: 38/38 checks. Naturally gathered 24 oak logs generated 72 OriginCoin from the actual paid yard. A Copper-era import was blocked; day20 Bronze unlock was real. UI confirmed 12 bronze for 48 OC. All three lighting plans completed by day21, consuming 5 imported bronze, retaining 7 owned; buyer retained 24 OriginCoin. Full schema1 and schema4 ordinary game save/reload exact; stale, depleted and tampered import receipts rejected. The only QA acceleration was explicit inherited research points.
* `verify_finite_metal_import_modern.gd`: 60/60 checks on explicitly labelled flat terrain and finite non-import bill/ration input fixture. Actual 24 completed shelters, day210 Modern progression, ordered paid currency research, completed researched yard, three actual owned-log exports for 216 OC, two purchases of 24 aluminum each for total 192 OC. Both exact labs completed through real named-work paid stages by day240, consuming 36 aluminum, retaining 12 owned and 24 OC; no automatic stock replenishment. Exact normalized stock/construction/money/research/trade owner roundtrip; invalid older schema, altered quantity, pre-Modern date, missing historical milestones and postdated research refused. No full ordinary Modern geography/material-source playthrough or powered lab simulation is claimed.
* `verify_city_resource_supply_coverage.gd`: 281/281 assertions; existing source and guide ownership preserved.
* Existing expanded merchant and warehouse QA: 211/211, 231/231 cumulative, old schemas and exact 17 baseline offers unchanged. Existing calendar/research QA: 476/476.
* Physical Android hardware performance not measured by these headless checks.
