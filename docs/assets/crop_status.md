# OriginFall crop visual planning crosswalk

Canonical agriculture catalog has 193 separately named crop profiles. Verified botanical catalog has all 293 profiles mapped to 271 original mature plant primary assets and 22 shared visuals.

- 171 crop profiles map to already verified PLT visuals (163 explicit canonical matching plant links and 8 semantic/representative aliases). No extra 3D asset count.
- 22 distinct visual candidates remain pending real original art and validation; do not mark these complete until their source/GLB/Godot/QA are verified.
- Keep canonical crop IDs, products, harvest seasons, uses and resource mapping independent of the reused visual ID.
- Source-specific inconsistencies/uncalibrated crop type details are flagged in the crosswalk; never alter canonical text silently.
- This is visual deduplication, not implemented crop growth, farming systems, resource yields or physical Android FPS.

[Machine-readable current crosswalk](crop_visual_crosswalk.csv) · [Primary checklist](asset_checklist.csv.gz) · [Plant visuals](flora_status.md) · [Exact original agriculture source](../ecology/agriculture/originfall_crops_cultivation_seasons_harvest_master_plan_001_CRP_000001_000193.md.gz) · [Exact original botanical source](../ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz).
Read the canonical plant/crop records when assigning visuals. The read-only reproduction tool validates the canonical file Git hashes and emits the initial visual audit into an explicit destination; do not overwrite this authoritative crosswalk after new crop primary models are completed.
