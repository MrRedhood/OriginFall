# AG-A08 — Canopy Flora Far-Tier Cohort 2 Proposal

- **Status:** `unrun_Dot_cloud_required` (data/manifest only; **NOT live**)
- **Packs:** `8` · **Target roles:** **`39`** (`{'palm': 2, 'tree': 37}`)
- **Prior status breakdown:** `{'authored_card_static_R2_rejected': 36, 'other_authored_R2_not_approved': 3}`
- **Skipped:** `{'already_approved_far': 95, 'cohort1_already_selected': 20, 'remaining_non_canopy_deferred': 117}`
- **Policy gate:** `R2` in `[7, min(200, floor(0.75 * R1))]`, height ratio `0.85–1.15`, horizontal `0.65–1.35`, ground drift `<= 12%`, original wind shader & cards preserved.

## Packs & SHA-256 Pins

| Source Pack | Targets | Bytes | Disk SHA Verified | SHA-256 |
|---|---:|---:|---|---|
| `assets/runtime/flora/Botanical_Herbs_Flora_006.glb` | 1 | 2,409,984 | `True` | `243a2ed9dbc5ea29feb5ab55ae76d7eb38f051c49d8a2f0bf71d6f5eeee5a8e3` |
| `assets/runtime/flora/Fiber_Woodland_Flora_015.glb` | 7 | 2,709,620 | `True` | `351f229eb37ec79cc60f91327994bfd423e6ce3ec8893a5b1cc86c5547314ea6` |
| `assets/runtime/flora/Forest_Coastal_Ornamental_Flora_019.glb` | 3 | 2,751,812 | `True` | `1f52afd7f610e22281ef8f9b785922db7b2f20c8ed7f3b34748292c7b04e7539` |
| `assets/runtime/flora/Mediterranean_Tropical_Flora_013.glb` | 7 | 2,717,188 | `True` | `8b0837b7f31ea4f041008660bd2c5ca5e02ecfc2647a791589ab6b0c85eb1018` |
| `assets/runtime/flora/Nut_Trees_Flora_004.glb` | 6 | 2,549,808 | `True` | `dd57a1c9bc6977239bfc33930af63864269919438bd0e1ba9047e35d22586c9e` |
| `assets/runtime/flora/Orchard_And_Vegetable_Flora_012.glb` | 6 | 2,722,784 | `True` | `b5fa1368ec6c93ef30c4ab55b3de6225acbc0048c4eaaeb0fbd9d5278b9c3543` |
| `assets/runtime/flora/Plantation_Fiber_Flora_014.glb` | 1 | 2,594,936 | `True` | `3012019b2af67f1e2f9c7c4f8fcb3486238790e69a82f3f036ac7d11d230af0a` |
| `assets/runtime/flora/Timber_Palm_Flora_016.glb` | 8 | 2,994,756 | `True` | `d778cb2340c02cd08469dc1da3d1d108c2c639d24fa8d9a2423b82c4081c5a7e` |

## Target Canopy Flora Roles

| ID | Name | Kind | Form | R1 Tris | Current R2 | Target Max R2 | Status |
|---|---|---|---|---:|---:|---:|---|
| `PLT-000055` | Willow bark | `tree` | `willow` | 280 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000147` | Birch | `tree` | `birch` | 152 | 6 | 114 | `authored_card_static_R2_rejected` |
| `PLT-000149` | Maple | `tree` | `maple` | 196 | 6 | 147 | `authored_card_static_R2_rejected` |
| `PLT-000150` | Ash | `tree` | `ash` | 196 | 6 | 147 | `authored_card_static_R2_rejected` |
| `PLT-000151` | Elm | `tree` | `elm` | 196 | 6 | 147 | `authored_card_static_R2_rejected` |
| `PLT-000154` | Poplar | `tree` | `poplar` | 176 | 6 | 132 | `authored_card_static_R2_rejected` |
| `PLT-000155` | Pine | `tree` | `scots_pine` | 196 | 6 | 147 | `authored_card_static_R2_rejected` |
| `PLT-000156` | Spruce | `tree` | `spruce` | 292 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000195` | Mangrove red | `tree` | `red_mangrove` | 244 | 184 | 183 | `other_authored_R2_not_approved` |
| `PLT-000196` | Mangrove black | `tree` | `black_mangrove` | 224 | 200 | 168 | `other_authored_R2_not_approved` |
| `PLT-000199` | Sycamore | `tree` | `sycamore` | 236 | 184 | 177 | `other_authored_R2_not_approved` |
| `PLT-000122` | Olive tree | `tree` | `olive` | 212 | 6 | 159 | `authored_card_static_R2_rejected` |
| `PLT-000123` | Date palm | `palm` | `date_palm` | 184 | 6 | 138 | `authored_card_static_R2_rejected` |
| `PLT-000125` | Orange | `tree` | `orange` | 270 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000126` | Lemon | `tree` | `lemon` | 270 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000127` | Lime | `tree` | `lime` | 200 | 6 | 150 | `authored_card_static_R2_rejected` |
| `PLT-000129` | Pomegranate | `tree` | `pomegranate` | 264 | 6 | 198 | `authored_card_static_R2_rejected` |
| `PLT-000130` | Mango | `tree` | `orchard_mango` | 274 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000035` | Coconut | `palm` | `palm` | 152 | 6 | 114 | `authored_card_static_R2_rejected` |
| `PLT-000036` | Brazil nut | `tree` | `tree_brazil` | 204 | 6 | 153 | `authored_card_static_R2_rejected` |
| `PLT-000037` | Cashew nut | `tree` | `tree_cashew` | 184 | 6 | 138 | `authored_card_static_R2_rejected` |
| `PLT-000038` | Macadamia nut | `tree` | `tree_macadamia` | 176 | 6 | 132 | `authored_card_static_R2_rejected` |
| `PLT-000039` | Shea nut | `tree` | `tree_shea` | 184 | 6 | 138 | `authored_card_static_R2_rejected` |
| `PLT-000040` | Kola nut | `tree` | `tree_kola` | 176 | 6 | 132 | `authored_card_static_R2_rejected` |
| `PLT-000116` | Apple tree | `tree` | `orchard_apple` | 206 | 6 | 154 | `authored_card_static_R2_rejected` |
| `PLT-000117` | Pear tree | `tree` | `orchard_pear` | 274 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000118` | Peach | `tree` | `peach` | 206 | 6 | 154 | `authored_card_static_R2_rejected` |
| `PLT-000119` | Plum | `tree` | `plum` | 270 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000120` | Apricot | `tree` | `apricot` | 270 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000121` | Cherry | `tree` | `cherry` | 274 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000132` | Cacao tree | `tree` | `cacao_tree` | 298 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000157` | Fir | `tree` | `fir` | 274 | 6 | 200 | `authored_card_static_R2_rejected` |
| `PLT-000158` | Cedar | `tree` | `cedar` | 230 | 6 | 172 | `authored_card_static_R2_rejected` |
| `PLT-000159` | Larch | `tree` | `larch` | 230 | 6 | 172 | `authored_card_static_R2_rejected` |
| `PLT-000161` | Teak | `tree` | `teak` | 152 | 6 | 114 | `authored_card_static_R2_rejected` |
| `PLT-000162` | Mahogany | `tree` | `mahogany` | 196 | 6 | 147 | `authored_card_static_R2_rejected` |
| `PLT-000165` | Rubber tree | `tree` | `rubber` | 152 | 6 | 114 | `authored_card_static_R2_rejected` |
| `PLT-000166` | Cork oak | `tree` | `cork_oak` | 196 | 6 | 147 | `authored_card_static_R2_rejected` |
| `PLT-000169` | Ebony | `tree` | `ebony` | 196 | 6 | 147 | `authored_card_static_R2_rejected` |

## Notes for Dot Execution

- Execute via Dot's pinned Blender 4.3.2 canopy simplification pipeline (modeled on `antigravity/tools/ag_flora_tree_future_r2.py`), preserving all original R0/R1/R2 card nodes, UVs, textures, materials, transforms, and wind shader compatibility.
- **Deferred non-canopy backlog:** `117` remaining ground-cover/shrub/herb/flexible/stiff/aquatic flora stay untouched until canopy Cohort 2 completes.
