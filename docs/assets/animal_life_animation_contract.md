# OriginFall – existing animal model / animation connection

## Scope and verification

All 156 previously checked living animal primary IDs (96 FAU, 60 PAN) were read from the actual canonical mobile glTF files. 60 files contain their runtime meshes. Existing valid art is unchanged: no duplicated mesh, texture, species, or asset-catalog checkmark.

- 47 individual mobile rigs had 15 previously authored native clips; the other 109 models used one to three gestures.
- The action registry now has 1,369 supported semantic action bindings (native mappings plus 869 newly authored Blender-mathutils skeletal keyframe overlays). Unsupported family-inappropriate requests have 347 explicit, verified fallbacks rather than pretend fish drink or insects gallop.
- A Godot 4.8 compatibility-renderer headless integration test instantiated every exact primary, isolated its one near mesh and skeleton, resolved every action, sampled the actual imported skin's CPU-calculated weighted surface displacement at five times per supported action, and verified nonzero finite displacement. All 1,369 motions and all 347 fallbacks passed, with zero failures. Near/far budget, promotion, unknown-ID rejection and cleanup passed. This is playback evidence, not a physical Android FPS claim or a full biome simulation.
- Godot import adds constant reset tracks to unrelated rigs in a packed scene even when raw glTF channels were isolated. Presenter now discards these foreign rig tracks before pruning the imported scene, avoiding unresolved-track warnings and cross-species animation.

See the machine-readable actual Godot verification in animal_life_godot_verification.json.

## Integration and paths

Standalone Godot project: world_generation/. Run:

    python world_generation/tools/stage_animal_assets.py
    godot --headless --editor --path world_generation --import --quit
    godot --headless --path world_generation --script game/scripts/test_animal_animation_integration.gd -- /tmp/animal-integration.json

The staging script reads every canonical source file from the private repository, verifies its SHA256 and copies it to generated world_generation/animal_assets/. Do not commit these duplicate stage copies. The original GLB files under assets/runtime/fauna/ remain authoritative. --verify-only verifies an existing stage.

Instantiate res://game/scripts/animal_animation_presenter.tscn or preload the script. It is a render-only Node3D.

- show_entity(snapshot: Dictionary, local_position: Vector3, bearing: float, desired_action: String) -> bool.
- snapshot.id: stable unique entity identifier; snapshot.species_id: exact canonical model ID FAU-/PAN-. Optional snapshot.visual_detail = "far" forces distance LOD. Optional snapshot.action_sequence changes when a new nonlooping attack/death should be triggered, preventing replays every frame.
- local_position: render-local metres; bearing: radians clockwise from +Z towards +X. Per-asset orientation offset reconciles the two original authoring axes.
- Supported action vocabulary: idle, walk, run, flee, eat, drink, rest, attack, swim, fly, dead. get_active_action(id) returns the resolved semantic action; get_entity_visual_state(id) returns requested/resolved action, exact clip, source (native/authored/static distance), and detail state. Unknown ID or invalid snapshots safely return false; get_last_error() reports why.
- remove_entity(id), clear_entities(), set_detail_limit(max_near), get_visual_counts(). Defaults 24 near animated skins, 128 visual entities, bounded pack cache of 8. Further animals use static R1 district meshes (older detail assets retain their skeleton but no playing animation). Simulation entities are never removed or altered by visualization budget.
- Caller controls movement, collision, water/ground height, feeding, actual damage, death, resource conservation and ecology. No runtime networking, NPC AI, or OriginAI dependency.

## Authoring and capability limits

assets/authoring/animal_life/author_motion.py is the source of compact motion curves, authored using Blender's quaternion math with each exact glTF bind joint's basis. Articulated limbs/neck/head/tail where those bones exist, explicit monotonic terminal and one-shot threat actions, cyclic gait/feeding/swimming and appropriate group motions. Original native clips are reused where their actual established behavior matches. animal_animation_bindings.json records the canonical path, hash, near/distance node, exact joint and native clip list, supported capabilities, action source and unsupported fallback for every ID.

Remaining visual limitations: Some 109 simpler priority/legacy rigs have only five bones or folded wings, so bounded family-appropriate gestures are genuine skinned playback but not full biomechanically correct foot-by-foot locomotion, articulated flight extension, tentacle deformation, jaw chewing, fluid simulation, step IK or ragdolls. Full anatomy-specific rig upgrades remain needed for these cases. School/hive proxies represent group motion rather than individual fish or bees. The original near/distance art quality limits remain; no invented biological capabilities or automatic world changes. Do not label these gesture-level overlays as universal photorealistic locomotion.

Physical Android memory, thermals, FPS, terrain-contact and visual animation blending remain to be measured on integrated game. Validate all test paths again if runtime assets change.

## Editable animation-only Blender source

OriginFall_Animal_Life_Motions.blend preserves all 156 canonical bind skeletons with the 869 new Blender actions as individually named muted NLA tracks. Unhide the intended rig, unmute the intended action, and inspect its action curves. It is deliberately animation-only, so no original asset mesh or texture is copied. Actual reopen validated 156 rigs, 869 actions, and every one of 154,044 keyframe quaternion components against the exported runtime motion library. See animal_life_blender_verification.json. The original master assets remain separately editable.

## Juvenile connection

Optional juvenile_model_bindings.json and juvenile_motion_library.json extend the visual registry by model ID (JUV- plus the canonical adult ID), never increasing the canonical adult species count. Snapshot species_id is the actual requested model ID; taxon_model_id is the canonical adult ID; life_stage is an ecology-provided label. Dedicated juvenile models use their baked metre proportions at scale 1.0 and their own native and authored bind-compatible action curves. If the requested juvenile model is absent, the presenter can explicitly show an adult rig at a bounded lower scale using juvenile_visual_fallback=true and visual_scale (0.25–0.95). The visual state exposes dedicated_juvenile_model, juvenile_visual_fallback and visual_scale. This is not a dedicated juvenile asset and does not change the taxon registry or resource/accounting logic.

### Verified dedicated juvenile overlay result

20 new dedicated juvenile visual variants (11 wild mammal variants, nine domestic variants) now extend the exact canonical model-ID registry, in addition to the eight previously checked juvenile primaries already among the 156. Each variant uses its own physically baked juvenile mesh proportions. Native clips are selected from its own verified asset, not automatically retargeted from the adult model. The 17 additional juvenile-specific motion overlays were authored from its exact bind axes and saved in the editable animation-only OriginFall_Juvenile_Life_Motions.blend (20 reconstructed rigs, 17 actions, actual reopen compared 1,224 quaternion keyframe components against runtime data).

The dedicated juvenile Godot integration passed 160 supported skin-motion actions and 60 inapplicable-action fallbacks across all 20 variants, including model identity, baked scale1 despite a requested fallback scale, and transition back to each adult model. See juvenile_life_godot_verification.json and juvenile_life_blender_verification.json. The updated base all-action test also checks that the genuine PAN-000003 chick and PAN-000054 juvenile boar are not shrunk, that scaled adult fallback is explicitly labeled, and that declared dedicated juvenile art with missing binding is rejected instead of silently misreported.

The staging helper now verified 80 exact runtime GLBs, 129,128,036 bytes, for the 156 base model IDs and 20 added juvenile variant IDs. This is on-disk staging size, not resident Android memory. R0 assets instantiate selectively within the existing visual budgets. All other juvenile visual stages without authored art remain explicit adult-scale fallbacks; they must not be counted as created juvenile meshes.
