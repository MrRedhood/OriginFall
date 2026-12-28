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
