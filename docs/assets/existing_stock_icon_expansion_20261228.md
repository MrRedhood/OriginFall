# Exact existing stock icons — 172 resource/asset references

No new 3D primaries, resource definitions, inventory quantities, placement
or simulation are introduced. These are additional World guide and profile
icons for already verified existing PRS/PFS stock meshes. Use the exact
canonical resource IDs already set in the current rich profile registry;
do not reuse a generic crate/stone/fruit image for a different material.

## Audit and provenance

The current PRS and PFS profile records were joined by stable ID with the
existing nonbuilding visual-index records. Only exact resource IDs present
in the current production catalog and absent from the icon map were chosen.
Each chosen asset had one exact recorded R0 mesh. Ten local source GLBs
matched their recorded Git blob SHA and embedded mesh-node names; no
guessed node names, aliases, or new assets were accepted. The [provenance
manifest](../../assets/qa/existing_stock_icon_expansion_manifest.json)
records every resource ID, asset ID, canonical name, era/category, exact
source-status file/blob, source GLB path/Git SHA/SHA256, exact R0 node,
actual imported mesh triangle/vertex/bounds, render hash, icon pixel hash
and atlas rect.

| Actual atlas | New tiles | Dimensions | Compressed PNG bytes |
|---|---:|---:|---:|
| [Early food](../../assets/icons/stock/existing_stock_early_food_icons.png) | 39 | 1024 × 640 | 509,554 |
| [Early material](../../assets/icons/stock/existing_stock_early_material_icons.png) | 31 | 1024 × 512 | 374,738 |
| [Later food](../../assets/icons/stock/existing_stock_later_food_icons.png) | 50 | 1024 × 896 | 659,100 |
| [Later material](../../assets/icons/stock/existing_stock_later_material_icons.png) | 52 | 1024 × 896 | 671,997 |
| Total | 172 | 4 atlases | 2,215,389 |

Seventy Stone Age resource records were prioritized, including actual
river pebble, river gravel, alluvial clay, flint, limestone, river sand,
berries, nuts, fruit, mushrooms, shellfish and ostrich egg stock.
The later group includes existing agricultural, prepared food, raw mineral,
and civilian construction material stock visuals. The source art remains
city-scale stylized original asset geometry, not newly authored or
photorealistic botanical/geological detail.

## Rendering and QA

All 172 actual R0 nodes were imported into Blender 4.3.2 and individually
rendered using their own vertex colors and transparent background.
Each visible crop is scaled into a 128×128 tile with at least an 8px
transparent margin. Every tile has distinct actual pixel SHA256 and
nonempty visible content. The four actual contact sheets were visually
reviewed; no silhouettes were generated or substituted.

- [Early food contact](../../assets/qa/existing_stock_early_food_contact.jpg)
- [Early material contact](../../assets/qa/existing_stock_early_material_contact.jpg)
- [Later food contact](../../assets/qa/existing_stock_later_food_contact.jpg)
- [Later material contact](../../assets/qa/existing_stock_later_material_contact.jpg)

Repository PNGs and runtime PNGs are byte-identical. The current
ResourceVisuals atlas loader uses the existing two-atlas LRU; no new 3D
asset is loaded when browsing icons. Against an isolated copy of the exact
current profile/guide scripts and data, Godot 4.8 verified 1,260 assertions,
zero failures, all 172 imported resource/asset icon identities and pixels,
nine actual profile and World guide selections, and cumulative atlas byte
limits. The unchanged full resource-icon regression passed 483 total
references with zero failures and a cache size of two.

Candidate cumulative budget with the then-current 12 base icon atlases:
16 atlases, 3,215,262 compressed PNG bytes. Recheck the cumulative budget
against current main when merging parallel additions: maximum 32 atlases
and 8 MiB compressed bytes. These PNG file sizes and LRU checks are not
physical runtime RAM or FPS measurements.

## Developer reproduction

The complete private checkout already contains the exact selected GLBs.
Use the published evidence manifest and original assets; no generative
or network runtime dependency:

    blender -b --python assets/authoring/stock_icons/render_exact_stock.py -- /path/to/OriginFall /tmp/stock-icons
    python3 assets/authoring/stock_icons/package_stock_icons.py /tmp/stock-icons

The output candidate contains only icon display bindings and atlases for
the already canonical exact resource identities. Merge additively; never
replace existing atlas mappings or alter ownership/stock rules. The actual
profile catalogue, resource counts, completed primary count, ecology,
construction, and OriginAI remain unchanged.
