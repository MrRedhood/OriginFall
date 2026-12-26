# OriginFall crop visual planning crosswalk

Canonical agriculture catalog has 193 separately named crop profiles. Verified botanical catalog has all 293 profiles mapped to 271 original mature plant primary assets and 22 shared visuals.

- 171 crop profiles map to already verified PLT visuals (163 explicit canonical matching plant links and 8 semantic/representative aliases). No extra 3D asset count.
- Ten distinct crop primary models verified; 12 additional distinct visuals now verified in Batch 002; do not mark these complete until their source/GLB/Godot/QA are verified.
- Keep canonical crop IDs, products, harvest seasons, uses and resource mapping independent of the reused visual ID.
- Source-specific inconsistencies/uncalibrated crop type details are flagged in the crosswalk; never alter canonical text silently.
- This is visual deduplication, not implemented crop growth, farming systems, resource yields or physical Android FPS.

[Machine-readable current crosswalk](crop_visual_crosswalk.csv) · [Primary checklist](asset_checklist.csv.gz) · [Plant visuals](flora_status.md) · [Exact original agriculture source](../ecology/agriculture/originfall_crops_cultivation_seasons_harvest_master_plan_001_CRP_000001_000193.md.gz) · [Exact original botanical source](../ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz).
Read the canonical plant/crop records when assigning visuals. The read-only reproduction tool validates the canonical file Git hashes and emits the initial visual audit into an explicit destination; do not overwrite this authoritative crosswalk after new crop primary models are completed.

## Crop Batch 001: newly required distinct field and orchard morphology

| Status | ID | Crop | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | CRP-000149 | Spelt | 300 | 88 | 42 | spelt; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000150 | Pearl millet | 354 | 100 | 50 | pearl_millet; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000151 | Finger millet | 468 | 156 | 64 | finger_millet; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000152 | Black gram | 618 | 52 | 52 | black_gram; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000153 | Lupin | 846 | 168 | 72 | lupin; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000154 | Adzuki bean | 618 | 104 | 104 | adzuki; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000156 | Winged bean | 604 | 60 | 60 | winged_bean; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000164 | Zucchini | 328 | 84 | 64 | zucchini; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000169 | Strawberry cultivated | 568 | 100 | 80 | cultivated_strawberry; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000173 | Kiwi fruit | 456 | 132 | 66 | kiwi; mature, seedling, vegetative, flowering, stressed, harvested, dead. |

171 crop profile records already reuse existing PLT assets; no duplicate plant meshes are counted. 10 newly verified CRP visuals in first batch. Separate crop harvest/use records retained and resource IDs pending. Existing PLT aliases retain only already-existing visual states; flowering/vegetative/stressed coverage remains future work for shared forms.

[Editable Blender source](../../assets/blender/crops/Crop_Field_Orchard_001.blend) · [Runtime GLB](../../assets/runtime/crops/Crop_Field_Orchard_001.glb) · [Actual master and R0 sheet](../../assets/qa/crop_field_orchard_001_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/crop_field_orchard_001_lods.jpg) · [Growth state sheet](../../assets/qa/crop_field_orchard_001_states.jpg) · [32px projection](../../assets/qa/crop_field_orchard_001_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Crop_Field_Orchard_001_map.png) · [Validation manifest](../../assets/qa/crop_field_orchard_001_manifest.json).

## Crop Batch 002: distinct orchard, industrial oilseed and forage morphology

| Status | ID | Crop | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | CRP-000175 | Pistachio | 538 | 158 | 96 | pistachio; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000176 | Almond | 438 | 158 | 96 | almond; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000178 | Sunflower | 150 | 49 | 34 | sunflower; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000179 | Rapeseed | 492 | 67 | 40 | rapeseed; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000180 | Sesame | 556 | 92 | 62 | sesame; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000181 | Safflower | 588 | 94 | 53 | safflower; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000182 | Castor bean | 878 | 140 | 94 | castor; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000183 | Oil palm | 836 | 272 | 186 | oil_palm; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000184 | Mustard seed | 308 | 67 | 40 | mustard; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000185 | Niger seed | 516 | 78 | 44 | niger; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000188 | Napier grass | 624 | 150 | 100 | napier; mature, seedling, vegetative, flowering, stressed, harvested, dead. |
| ✅ | CRP-000191 | Vetiver | 660 | 150 | 100 | vetiver; mature, seedling, vegetative, flowering, stressed, harvested, dead. |

171 crop profile records already reuse existing PLT assets; no duplicate plant meshes are counted. 12 newly verified CRP visuals in second batch, 22 new unique CRP primaries total across batches 001–002. 193/193 crop profile visual links are represented (171 shared +22 primary). Separate crop harvest/use records retained and resource IDs pending. Existing PLT aliases retain only already-existing visual states; flowering/vegetative/stressed coverage remains future work for shared forms.

[Editable Blender source](../../assets/blender/crops/Crop_Oilseed_Orchard_Forage_002.blend) · [Runtime GLB](../../assets/runtime/crops/Crop_Oilseed_Orchard_Forage_002.glb) · [Actual master and R0 sheet](../../assets/qa/crop_oilseed_orchard_forage_002_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/crop_oilseed_orchard_forage_002_lods.jpg) · [Growth state sheet](../../assets/qa/crop_oilseed_orchard_forage_002_states.jpg) · [32px projection](../../assets/qa/crop_oilseed_orchard_forage_002_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Crop_Oilseed_Orchard_Forage_002_map.png) · [Validation manifest](../../assets/qa/crop_oilseed_orchard_forage_002_manifest.json).
