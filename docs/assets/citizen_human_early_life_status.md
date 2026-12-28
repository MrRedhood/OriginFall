# Human early-life visual archetypes

Twelve independent fully clothed human Blender visual archetypes correspond exactly to the twelve requested CIT IDs: infant, young-child and adolescent, two visual appearance variants under each existing male/female presentation label. This is **art and presentation only**, not biological sex classification, naming generation, reproduction, children spawning, age progression, parentage or population authority. The original 126 checked citizen IDs and all five canonical founder bindings are unchanged.

## Original age-appropriate visual design

- **Infant:** 0.56–0.63 m illustrative recumbent visual length, rounded cranial proportions and closed resting eyelids, integrated cloth swaddle and soft resting pad. The new six-bone resting rig has only idle_rest_breathing (gentle chest breathing and small head movement); no walking/crawling/limb gait clips. The integral mat is visual support, not a resource or gameplay object.
- **Young child:** actual independently authored child skeleton (0.89–0.97 m illustrative height), a shorter leg/body ratio, juvenile cranial ratio, neutral covered torso and compact hand/limb anatomy. Short stride and modest arm motion with a distinct cycle duration. All bodies fully covered by tunic and trousers.
- **Adolescent:** independent taller, longer-limbed proportions (1.44–1.58 m illustrative height), age-neutral garments, different head/body and shoulder/hip dimensions. Natural restrained walk/idle. Both stages reuse the project’s existing original continuous garment and facial mesh authoring helpers with new age-specific skeletons and geometry, not scaled adult assets.

The visual labels are neutral deterministic catalog alternatives and do not imply sex-specific child biology, romance, consent or reproductive capability. Each geometry is original, with independent skin/hair/cloth and shape variation. These are improved strategy-scale models, not photoreal scans. No outside scans, assets or external references were used.

## Runtime art and integration

The new 12 packs are stored under the existing assets/runtime/citizens/SPC-000001/ path, each with exact R0 and R1 selected mesh under its own independent rig. A single editable source contains all 12 original models (SPC-000001-early-life.blend). Close mesh R0 is intended for bounded inspection; ordinary R1 preserves weighted motion with reduced geometry. Existing 128×128 original packed micro-normal textures and PBR materials, including exact cloth material semantics, retain the existing palette workflow. No new R2 is claimed.

The normalized registry includes 138 total existing+new archetypes / 68 groups. Builder reconstructs the exact old 126 rows and five founder mappings unchanged. Native view adapter accepts authoritative human stages 1, 2 and 4 only as their exact infant, young-child and adolescent visual groups. Stage 0/newborn, unknown presentation body, unsupported species and absent exact group remain unsupported; there is no adult or child fallback. The resolver rejects a registered infant walking clip before asset loading. Preview animation uses its existing idle-selection rule, so resting infant motion is explicitly available and no movement is fabricated.

## Root integration checklist

1. Copy the new exact runtime/source/authoring files, manifest, normalized registry candidate and early-life QA test. Existing authoring dependencies create_hominins.py, citizen_realistic_geometry.py, citizen_realistic_materials.py are reused unchanged; do not replace those source files or regenerate prior IDs.
2. Apply patches/human_early_life_mapping.patch (or merge its minimal hunks into latest concurrent root changes): registry builder, strict resolver stage and infant-motion check, native copied page adapter mapping, existing regression QA and character-workflow sparse manifest/test entries. The patch also updates the original native contract test to preserve the actual fixture and test clearly labeled synthetic ABI-shaped stage rows.
3. Run registry builder --check, stage exact citizen files, actual Godot import and new/full regression tests. This lane does not modify primary asset counts, completion checkmarks, existing names or simulation behavior. Accept the twelve entries in the registers only after the root verifies the merged result.
4. Physical Android hardware performance remains unverified. Host and exact asset staging results are not a low-end Android FPS claim.

## Rebuild and validation

From repository root:
- blender -b -t 2 -P assets/authoring/citizens/create_human_early_life.py
- python assets/authoring/citizens/verify_human_early_life_binary.py
- blender -b -t 2 -P assets/authoring/citizens/verify_human_early_life_blender.py
- blender -b -t 2 -P assets/authoring/citizens/render_human_early_life.py and python assets/authoring/citizens/assemble_human_early_life_gallery.py for the rendered source review (Pillow development-only).
- python world_generation/tools/build_citizen_visual_registry.py --repo-root . --check
- python world_generation/tools/stage_citizen_assets.py --repo-root . --project <isolated Godot project>
- godot --headless --path <project> --editor --import --quit and godot --headless --path <project> --script res://character_qa/verify_citizen_early_life.gd, with existing visual/render/active budget and actual native contract QA scripts.

## Verified evidence

- Actual GLB binary: 1,177/1,177 checks, including unique exported vertex hashes, skin weights, real embedded normal-map pixels and actual infant motion channels restricted to chest scale and tiny head rotation.
- Blender 4.3.2: 336/336 checks after reopening source, 45,030 moved vertices across sampled actual animations, 40 sampled child/adolescent walk garment states with zero sampled visible tunic/trouser overlaps, bounded joint deformation.
- Godot 4.8: dedicated early-life QA 344/344, all 24 selected imported tiers and 40 actual local clips sampled, eight infant tiers resting only. Full citizen visual QA 2,572/2,572 (138 archetypes, 276 actual imported tiers, 464 sampled local clips, 100/100 unique deterministic same-group visual recipes); render budget 322/322; active render budget 21/21; native contract 138/138, including all 37 actual existing native fixture identities and separately labeled synthetic early-life ABI view rows.
- Existing artifact hashes retained for 126 prior normalized registry rows, no founder remapping. Exact citizen staging 73 packs / 71,633,956 raw GLB bytes under existing 96 MiB cap; no allowance changed.
- Actual Blender source gallery and motion review inspected. Same-world-scale comparison shows recumbent infant, compact young child, and taller independently modeled adolescent. No actual newborn stage, physical phone FPS, reproductive behavior, or face/flight animation inferred.

The lane is ready for root integration and asset-register acceptance, not an assertion of final full-game production readiness.
