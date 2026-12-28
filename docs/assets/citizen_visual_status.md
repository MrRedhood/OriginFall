# Citizen visual archetypes — verified asset foundation

**Status:** original strategy-camera character art and render-only selection verified. Not a canonical-population integration, final close-up art pass, or physical Android performance result.

## Actual new asset count

- 122 unique primary visual archetypes, covering all 15 approved `SPC-000001`–`SPC-000015` species in 60 adult/child × male/female visual groups.
- At least two distinct base geometry variants per group; 42 hominin archetypes include the five distinct existing founder appearances, 40 Sylvan/Stonekin/Marshborn/Tidefolk/Dunewalker, 40 Frostbound/Aerie/Noctari/Verdant Mycari/Astral Nomad.
- 15 editable Blender sources, 57 exact GLB packs/individual files totaling 13,356,840 bytes, 244 R0/R1 tier representations. LODs, rigs and animations are not extra primary asset counts.
- R0 maximum 1,492 actual triangles per visible actor; R1 maximum 500. No R2 detail mesh provided; far aggregation must use a marker or omit the actor rather than silently loading a heavier tier.
- 204 rigged tier instances, 40 static R1 proxies from SPC-000011–000015. Idle/walk are initial motions, not full occupation, infant, flying, swimming or continuous-aging animation libraries.

All children are age-appropriate, fully clothed, nonsexual visual models. Extinct-inspired lineages are explicit fictional visual interpretations. No physical traits set personality, intelligence, social standing or reproductive outcomes. The five founder visual bindings select Om, Mira, Ananya, Kavya and Ishita without adding inhabitants or changing names/ages. The art is original strategy-scale geometry/materials, not photographic close-up realism; the detailed final art pass remains separate.

## Actual verification

- Original authoring lane reports: hominins 1,050 GLB + 3,276 Godot checks; SPC-000006–000010 560 structural + 830 Godot + 80 independent sampled extraction checks; SPC-000011–000015 623 structural + 405 actual Godot checks, zero failures in each final lane.
- Unified Godot 4.8 QA: **2,314 checks, zero failures**, 244 actual independently extracted tier instances, exact triangles, 204 skeletons and local animation players, **408 sampled clips**, 100 distinct visual recipes in a deterministic 100-human test. Stable identities across view reorder and displayed-name change; duplicate/oversized/unsafe registry and invalid tier inputs rejected. Actual material tags, bounded loader and palette cache checked. No fabricated names.
- Original Blender contact sheets and SHA256 file manifests retained; reviewed and refined two initial visual groups to reduce disconnected toy-like joints and improve silhouette/material details. These are actual source-model renders, not an AI image mock-up.

## Use later

`world_generation/game/data/citizen_visual_registry.json` is a normalized checked visual registry, rebuild with `tools/build_citizen_visual_registry.py --repo-root <repository> --check`. Each record references an exact source GLB, stable ID, verified SHA, triangle budgets, motion keys, and known node names. `tools/stage_citizen_assets.py` stages only these checked packs. Normal game export does not automatically include all citizen art before its actual provider integration.

`citizen_appearance_resolver.gd` accepts explicit copied authoritative entity/species/stage/visual-sex/appearance seed and display name; `citizen_visual_presenter.gd` performs a bounded threaded load, exact actor subtree/motion extraction, selected LOD and safe cloth variation. SDK-independent QA is in `world_generation/character_qa/verify_citizen_visuals.gd`, deliberately separate from the current independent game suite requiring no citizen pack. Do not let this visual layer create humans, name them, advance their biology, assign jobs or simulate resources. Use actual OriginAI integration contract and physical-device profiling before shipping.

## Exact QA evidence

See `world_generation/verification/citizens/` for normalized registry verification, source pack hashes, and actual Godot output. Original authoring source and visual renders are inside the `assets/authoring/citizens`, `assets/blender/citizens`, `assets/runtime/citizens`, `assets/qa/citizens` hierarchies.

## Human elder follow-up (28 December)

Four new primary IDs (two male-shaped, two female-shaped human elder
archetypes) add original age-specific geometry and grey/pepper hair. Retain
all original 122 visual rows and five founder bindings exactly. New total
**126** citizen primaries in **62** groups. 16 Blender source files, 61 checked
GLBs totalling 13,802,108 bytes, 252 runtime tiers. LOD R0 maximum 1,492
triangles, R1 maximum 500. Elder models have 18-bone idle/walk rigs in both
tiers; original artist report [human elder status](citizen_human_elders_status.md).
Combined actual Godot QA 2,382 checks / zero failures, 252 imported meshes,
212 skeletons/animation players, 424 sampled clips and 100/100 deterministic
same-group signatures. Native citizen fixture now maps all 37 real native
human rows (including its elder) with 132 checks, zero failures. Other
life stages and nonhuman native mapping remain explicitly unbound.
Evidence in `world_generation/verification/integration/`; prior 122-model
results above are the historical checkpoint, not the new total.


## 28 December 2026 – Original citizen realism and mobile LOD pass

All existing 126 IDs and five founder appearance bindings are unchanged (62
species/age/sex groups). First-person photoreal portraits remain out of scope;
these are original strategy-camera game models with continuous joint meshes,
differentiated adult proportions, tactile clothing, facial geometry and PBR
maps. Human and lineage models were fitted through actual posed geometry
checks; children retain age-appropriate clothing and body proportions.

- 46 hominin/elder archetypes: 8,294–8,838 close triangles, 500 mid, 5,290 static checks, 6,164 Godot checks, 414 Blender topology checks and 230 tested walk poses without tunic/trouser intersections.
- 40 Sylvan through Dunewalker: 7,880–9,158 close / 713–731 mid triangles; 1,458 structural, 400 source, 1,155 Godot and 80 extracted gait checks.
- 40 Frostbound through Astral Nomad: 7,330–8,624 close / 573–698 mid triangles; 1,008 GLB checks, 600 Blender deformation checks and 605 Godot checks.
- 61 exact runtime GLBs total 66,147,100 bytes on disk. R0 maximum 10,000, R1 maximum 1,000; six-pack cache, eight close characters and 130k active actor triangle hard ceilings. Profile-level budgets are lower. These are ceilings, not measured physical Android FPS or memory residency.
- Authored source files and actual review images reside in the Blender and QA directories. Each existing ID remains one primary, no counts accrue from refinement, variants or shared art. Mid-tier static models are not falsely described as animated.

## Early human life stages

Added 12 separately authored age-appropriate human models, four each for
infant (resting/breathing only), young child and adolescent. Fully clothed
original proportions, PBR and authored eligible motions; no biological
identity derived from the presentation-body selector. All 126 earlier
visual definitions and five founder mappings remain byte-equivalent rows.
Total now 138 checked archetypes/68 groups, 73 exact GLB packs and 71,633,956
source bytes. Stage 0 and currently unsupported native species are still
explicitly unbound. Existing actual native fixture's 37 identities survive
unchanged; 1/2/4 stage mapping tested using labeled native-shaped test rows,
not newly fabricated canonical births.

Verified 1,177 binary, 336 Blender, 344 dedicated Godot, 2,572 full visual,
322 render budget, 21 active budget and 138 native presentation checks;
4,910 assertions passed. See [detailed early-life art QA](citizen_human_early_life_status.md).
