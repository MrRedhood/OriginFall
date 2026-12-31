# AG-A05 — Material & Asset Evidence Handoff (5 Blocked Plans)

- **production_catalog.json SHA-256:** `b3894b159ebed372bee43085cc2d2f6202345199c6b165acd5a76c127794dc0f`
- **refined_metal_material_visual_resolver.json SHA-256:** `a05503acb5a89bf1dc9d82c1b0ecfd100d3fa551fbb98ccbeaf407efb12b7418`
- **Missing target profiles:** `0`
- **Boundary:** Read-only evidence handoff. Dot owns live `production_catalog.json`, geology, and the 5-plan closure. Astra owns powered industrial dispatch.

## 1. Blocked Construction Plans

| Plan ID | Name | Blocker | Shard | Verified Visual Files |
|---|---|---|---|---|
| `LGT-000011` | Fire basket beacon — open rod cage and pedestal | `cast_bronze` | `LGT.json` | 2/2 exist |
| `LGT-000019` | Roadside oil lantern — rough wooden post and small lantern hood | `cast_bronze` | `LGT.json` | 2/2 exist |
| `LGT-000022` | Courtyard tripod lamp — three-legged metal stand and flame saucer | `cast_bronze` | `LGT.json` | 2/2 exist |
| `BLD-000928` | Electricity Applied Research Laboratory | `aluminum_ingot` | `BLD_7.json` | 2/2 exist |
| `BLD-000929` | Computing Applied Research Laboratory | `aluminum_ingot` | `BLD_7.json` | 2/2 exist |

## 2. Exact Recipe Chain Status

### `cast_bronze` — blocks `LGT-000011`, `LGT-000019`, `LGT-000022`
- **Existing recipes in catalog:** `['copper_ingot', 'bronze_stock', 'cast_bronze_stock']`
- **Missing upstream recipe producers:** `['refined_copper', 'tin_ingot']`
- **Existing catalog workstations:** `['BLD-000221', 'BLD-000223']`
- **Owner:** Dot (live production catalog & geology)
- **Missing raw/source steps:**
  - finite copper ore extraction (native_copper / malachite / malachite_ore)
  - finite tin ore extraction (cassiterite / cassiterite_ore / cassiterite_placer_concentrate)

### `aluminum_ingot` — blocks `BLD-000928`, `BLD-000929`
- **Existing recipes in catalog:** `[]`
- **Missing upstream recipe producers:** `['aluminum_ingot']`
- **Existing catalog workstations:** `[]`
- **Owner:** Dot (live production catalog) + Astra (powered industrial dispatch)
- **Missing raw/source steps:**
  - finite bauxite extraction (bauxite / PRS-000070)
  - industrial alumina refining + electrolytic smelting route (requires power gating coordinated with Astra)

## 3. Verified Existing Source/Asset Candidates

### Bronze / Copper / Tin Chain

| Asset ID | Name | Shard | In `workstations` |
|---|---|---|---|
| `PRS-000139` | Native copper specimen | `PRS.json` | `False` |
| `PRS-000140` | Malachite banded ore stock | `PRS.json` | `False` |
| `PRS-000143` | Cassiterite ore specimen | `PRS.json` | `False` |
| `PRS-000182` | Cast metal ingot stock (copper exemplar) | `PRS.json` | `False` |
| `BLD-000182` | Shallow Copper Ore Pit | `BLD_1.json` | `False` |
| `BLD-000183` | Tin Ore Streamworks | `BLD_1.json` | `False` |
| `BLD-000201` | Copper Smelting Furnace | `BLD_1.json` | `False` |
| `BLD-000202` | Tin Smelting Furnace | `BLD_1.json` | `False` |
| `BLD-000203` | Bronze Smelting Furnace | `BLD_1.json` | `False` |
| `BLD-000211` | Copper Refining Works | `BLD_1.json` | `False` |
| `BLD-000212` | Tin Refining Works | `BLD_1.json` | `False` |
| `BLD-000213` | Bronze Refining Works | `BLD_1.json` | `False` |
| `BLD-000221` | Copper Casting Foundry | `BLD_1.json` | `True` |
| `BLD-000222` | Tin Casting Foundry | `BLD_1.json` | `False` |
| `BLD-000223` | Bronze Casting Foundry | `BLD_1.json` | `True` |
| `BLD-000231` | Copper Forging Workshop | `BLD_1.json` | `False` |
| `BLD-000232` | Tin Forging Workshop | `BLD_1.json` | `False` |
| `BLD-000233` | Bronze Forging Workshop | `BLD_1.json` | `False` |

### Aluminum / Bauxite Chain

| Asset ID | Name | Shard | In `workstations` |
|---|---|---|---|
| `PRS-000070` | Bauxite mining site | `PRS.json` | `False` |
| `PRS-000152` | Bauxite ore stock | `PRS.json` | `False` |
| `BLD-000210` | Aluminum Smelting Furnace | `BLD_1.json` | `False` |
| `BLD-000220` | Aluminum Refining Works | `BLD_1.json` | `False` |
| `BLD-000230` | Aluminum Casting Foundry | `BLD_1.json` | `False` |
| `BLD-000240` | Aluminum Forging Workshop | `BLD_1.json` | `False` |
| `BLD-000250` | Aluminum Metal Finishing Works | `BLD_1.json` | `False` |
| `BLD-005616` | Aluminium smelter hall | `BLD_43.json` | `False` |

## 4. Metal Visual Resolver Coverage

- Mapped keys found: `['aluminum_ingot', 'bronze_ingot', 'cast_bronze', 'copper_ingot', 'refined_copper', 'tin_ingot']`

## 5. Key Integration Recommendation for Dot

1. **`cast_bronze` is closer than `aluminum_ingot`:** `copper_ingot`, `bronze_stock`, and `cast_bronze_stock` recipes already exist on `BLD-000221` and `BLD-000223`, and all ore/smelter/refinery/foundry visual assets (`PRS-000139/140/143`, `BLD-000182/183`, `BLD-000201–203`, `BLD-000211–213`, `BLD-000221–223`) are already verified. Only finite copper/tin ore extraction and recipes producing `refined_copper` and `tin_ingot` remain.
2. **`aluminum_ingot` has verified visual assets (`PRS-000070/152`, `BLD-000210/220/230/240/250`, `BLD-005616`) but zero producer recipes and no registered workstation in `production_catalog.json`.** Real closure should wait for finite bauxite geology + industrial electricity gating (Astra AS-U01/U09) rather than inventing a non-powered placeholder route.
