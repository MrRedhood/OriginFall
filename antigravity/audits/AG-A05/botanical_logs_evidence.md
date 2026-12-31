# AG-A05 Addendum — Exact Botanical Log Witness Audit (7 Sawmill Inputs)

- **Target logs checked:** `7`
- **With exact authored species model/ecology witness:** `1`
- **Missing exact authored species profile:** `6`
- **Rule honored:** No generic oak/pine IDs substituted.

| Log Resource ID | Producers | Consumers | Exact `PLT` Match | Current Gather Binding |
|---|---:|---:|---|---|
| `english_oak_log` | 0 | 4 | NONE | — |
| `sessile_oak_log` | 0 | 2 | NONE | — |
| `white_oak_log` | 0 | 2 | NONE | — |
| `northern_red_oak_log` | 0 | 2 | NONE | — |
| `scots_pine_log` | 0 | 4 | `PLT-000155` (form=`scots_pine`, wood=`240`) | `world_generation/data/gather_bindings.json` → `{'wood': 'pine_log'}` |
| `eastern_white_pine_log` | 0 | 2 | NONE | — |
| `lodgepole_pine_log` | 0 | 2 | NONE | — |

## Summary for Dot

- **`scots_pine_log`:** Exact authored species match exists (`PLT-000155`, `form: "scots_pine"`, `wood_capacity: 240`, `growth_ticks: 10950`). `gather_bindings.json` currently maps `PLT-000155` `wood` → generic `pine_log` rather than `scots_pine_log`.
- **Remaining 6 species** (`english_oak_log`, `sessile_oak_log`, `white_oak_log`, `northern_red_oak_log`, `eastern_white_pine_log`, `lodgepole_pine_log`): **0** exact authored `PLT` / ecology witnesses exist in the current repository. Do not substitute generic oak/pine IDs; either author distinct species assets (under AG-A12) or keep those electric-sawmill variants gated.
