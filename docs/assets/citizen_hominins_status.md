# OriginFall citizen visual foundation — hominin lane

## Verified art
- 42 original independently exported citizen archetypes from five hominin species IDs (SPC-000001 through SPC-000005).
- Each of adult male, adult female, child male and child female has two shape variants per species, with two additional human adult female archetypes for the canonical founder presentation bindings.
- Important: these are fictional strategy-game interpretations, not anthropological reconstructions or claims about extinct lineages. No new canon, personality, genealogy or naming system is introduced.
- Every archetype has clothing, age-appropriate physical proportions, and editable Blender geometry. Variant silhouettes use independently sized frames, facial proportions, different irregular hairline geometry, tunic cuts and material variation. Artistic refinement embeds the shoulder sleeve inside the torso, tapers arms/hands and legs, models flat-soled boots, models asymmetrical cloth folds and cuff seams, and uses muted rough cloth and subtle hair material variation. These are game-scale designs, not photorealistic close-up art.
- 5 editable compressed Blender galleries (one per species), 42 separate GLB assets. R0 1,214–1,334 triangles. R1 500 triangles. Both LODs share an 18-bone skeleton; only one mesh should render at a time. No R2 proxy supplied by this lane.
- 2 authored skeletal clips per model: idle and walk, in-place loops. The gameplay layer owns velocity/root position. No combat/work/facial animation supplied. No runtime animation state transitions or NPC simulation are included here.
- No external images, asset packs or per-person textures; vertex-weighted mesh with compact named materials. Runtime material names and semantic tint sets are given in the JSON registry. Skin/hair palettes are visual choices, not ancestry assertions.
- Five distinct exact founder appearances preserve names and ages only as presentation references. OriginAI remains authoritative for entity identity, actual name, lifecycle, profession, social state and population. Do not instantiate a population by enumerating this visual catalog.

## Evidence
- Blender 4.3.2 export completed for all 42 rigs.
- 1,050 binary GLB static assertions passed: SHA checks, 18-joint skin, named clip pair, exact mesh triangle counts, expected material names, no external buffers and all 42 distinct R0 raw position payload hashes.
- Godot 4.8 actual import of all 42 GLB scenes; headless script ran 3,276 checks with 0 failures: instance creation, both render LOD roles, skeleton/bone names, skinned vertex arrays, triangle budgets, clip presence and measured animated bone rotation after advancement. Not a phone frame-rate benchmark.
- The authoring gallery render is actual Blender geometry, not AI-generated concept art. The lane's visual scale is appropriate for overhead views; high detail close-ups and physical low-memory Android frame timing are still unverified.
- Never count LOD meshes or animation clips as additional unique citizens.

## Reproduce
From repo root (Blender 4.3+):
```sh
blender -b --python assets/authoring/citizens/create_hominins.py
```
The authoring script regenerates assets and basic records. Root integration may enrich that registry with verification results; preserve its canonical semantic fields when regenerating. Run the Godot import test in a temporary minimal project with a copy of the hominin species directories under `res://citizens/`. Use Compatibility renderer, import via `godot --headless --editor --path <project> --import`, and run the copied `verify_hominins.gd` via `godot --headless --path <project> --script verify_hominins.gd`.
