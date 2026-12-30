# Phase 4 — Local crisis chains

Verified starting commit `9472efce1a22c5bee10be250eb228207fc0b7312`. These are bounded deterministic changes to the existing independent city-builder owners, not OriginAI, a second citizen registry or a detached economy. No new art, violence, diplomacy, civilization splitting or planetary counts.

## Functional behavior

- Today's actual consumed water lots are assigned to the same ordered ration recipients. Sustained unprotected surface/rainwater exposure without a completed water-funded wash visit increases the bounded exposure counter (max 12); protected-source water or actual washing reduces it. Seven exposure days enable deterministic abstract illness risk. Existing ill residents increase risk, symptoms last 3–7 game days for a new illness, and adequate protected water / actual wash context speeds recovery. Adult illness reduces the real workforce, while minors never work or strike. No direct disease deaths, clinical diagnosis or medical cure are claimed. Existing hunger/thirst/temperature/old-age deaths remain authoritative.
- Only adults with a real positive income-tax payment in today's finite OriginCoin wages can begin a nonviolent tax strike. Starts require at least 65% tax, low wellbeing, and a deterministic independent willingness check; existing strikes end if the rate reaches 40% or below or wellbeing reaches 65. Work refusal is the union of the actual needs, illness and strike flags, so resolving one cause cannot silently overwrite another. The existing workforce, careers, construction, search, and economy use the resulting work capacity. Taxes cannot consume rations or mint currency. The UI may independently offer policy choices through existing commands.
- Sustained consecutive severe weather during a crop's growth stage delays the existing seasonal growth and causes yield damage beginning on the third day, 2% of baseline for each qualifying day, maximum 50%. Isolated storms still only interrupt suitable progress. Actual raw output is reduced at the existing harvest receipt, not debited twice or credited early. Farm panel reports expected damage-adjusted yield. One threshold journal warning and the final actual loss/expiry are derived from the authoritative field row; completed harvest units are exposed via `harvested_units(cycle_id)`.
- Named crisis transitions are reported through existing bounded `survival.report_since` events; names are limited to three examples plus count for large settlements. `crisis_view()` exposes current actual living illness, exposed and striking counts; `crisis_status(id)` is a small optional exact current living profile and returns nothing for a dead/unknown ID. No fictitious or mental-illness-linked crime events.

## Save and deterministic verification

Survival schema 3 adds four bounded per-resident fields. Schema 1/2 restores preserve previous `withholding` as basic-needs refusal and do not invent earlier outbreaks or paid-tax history. Modern restore checks field ranges, adult/union consistency, actual exposure-water receipt evidence, and valid OriginCoin historical tax owner for strike state. Existing ration, population and death chronology checks remain unchanged. Prior migration test now strips the four new fields when constructing its genuine schema-1 fixture. A direct low-level caller omitting the optional completed-service context retains its legacy behavior; the actual independent session always supplies actual `hygiene.washed_ids()` and `money.taxed_ids(day)` (including empty lists).

Crop schema 2 records deterministic streak, basis-point damage and first damage date. Restore replays actual climate and growth history, verifies precise damage and actual credited quantity. Migrated schema-1 rows (including active rows) retain original yield contract; after migration new cycles use current policy. No prior stock ownership changes. Both schemas are nested in the existing session checkpoint, with no duplicate state store.

## Reproducible local results

Run the respective `godot --headless --path world_generation --script res://game/tests/<file>.gd` suites from the imported project. Actual host Godot 4.8; complete raw metrics and hashes in the companion JSON. The new deterministic crisis fixture uses real source receipts, real bath facility and consumption, real guard career shifts and currency settlement. Full integration fixture uses actual seeded camp, no synthetic stock or citizen IDs.

| Scenario | Measured result |
|---|---|
| Sanitation gap, 30 living, 35 game days | 11 peak ill; 164 illness-person-days |
| Same fixture plus paid operational wash service | 192 actual wash visits; 73 illness-person-days |
| Protected water recovery | All 30 workers recovered by day 43; all rations conserved |
| Actual 80% tax, reduced to 0% | First strike day 12, peak 8 adult strikers, 56 real taxed shifts, 128 credits collected in taxes, all 30 workers recovered |
| OriginCoin conserved | 12,000 credits |
| Sustained 12-day drought, 400-tile wheat | 960 actual harvest units vs 1,200 migrated legacy; 240 potential units lost, exact receipt |
| Full actual V2 session | Day 3 exact deterministic save/replay, no fabricated stock |

| QA script | Assertions passed |
|---|---:|
| `verify_city_crisis` | 857/857 |
| `verify_city_crop_weather` | 41/41 |
| `verify_city_crisis_session` | 14/14 |
| `verify_city_citizen_survival` | 206/206 |
| `verify_city_tax_wellbeing` | 174/174 |
| `verify_city_citizen_families` | 59/59 |
| `verify_city_crop_farms` | 63/63 |
| `verify_city_citizen_money` | 1530/1530 |
| `verify_city_hygiene_care` | 166/166 |
| `verify_city_hygiene_session` | 11/11 |
| `verify_city_communal_leisure_session` | 28/28 |
| `verify_expanded_crop_assets` | 141/141 |
| `verify_citizen_render_projection` | 37/37 |
| Distinct local assertions | 3327/3327 |

The actual imported legacy V2 stage ran the new three suites plus related service, money, session, expanded crop and rendering regressions. Existing survival/tax/family/farm focused fixtures also passed using the code-only imported project. No physical Android results are claimed here. Disease is intentionally a small abstract nonfatal model, not a clinical or full epidemiology system; weather impact only during growing crop phases. Future work can add sanitation infrastructure, diseases and treatment with verified resource and service owners rather than inventing effects.
