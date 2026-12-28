# Fictional citizen visual archetypes: SPC-000006–000010 art revision 3

This original Blender authoring pipeline replaces the existing 40 primary visual archetypes in place, not additional citizens or simulation entities. Stable IDs, R0/R1 pack paths, 18 bone names, neutral fully clothed adult/child male/female groups, two appearances per group, and exact Idle/Walk clip naming remain unchanged. OriginAI owns identity, name, life state and behavior.

## New geometry and appearance

- Detailed original sculpt-like continuous facial topology with varied jaw/profile, cheekbones, orbital recesses, nasal bridge/tip, nostril detail, brows, almond eyes and subtle lips.
- Actual shaped hands and digits, Sylvan gripping fingers, Marshborn webbed fingers, shaped Tidefolk finlike ears; preserved species silhouettes and canonical palettes. Stonekin uses broader compact shape and subtle mineral-pattern skin coloration, Dunewalkers use elongated limbs and reduced protective eyelid opening.
- Adult shoulder/hip and garment fit variation, child-safe neutral prepubescent proportions and full clothing, different hairstyles where appropriate. Appearance is cosmetic, not assigned occupations, preferences or biology.
- Closed torso and sleeve meshes remeshed into a single connected manifold woven outer garment, then smoothed and decimated. Nearest original garment points transfer bounded normalized joint weights. Continuous pants and genuine fabric/boot/cuff transitions. Surface-conforming belt, hem, sash and woven decoration via raycast; no detached bars or exposed shoulder joints.
- Original shared 128x128 seamless grayscale color and normal maps (woven fabric, skin, hide, hair); per-material species palette factors and geometry-based vertex tint. Editable Blender source packs textures and reproduces standard glTF factor × color texture × vertex color. No external textures or copied anatomy.
- R0 uses a detailed strategy-camera close-inspection budget under 10k triangles, bounded by downstream actor caps; R1 is geometric simplification of the same authored model under 1k triangles and no more than five material surfaces. R1 is not an additional primary asset. Physical Android performance remains unverified.
- Idle and walk are actual joint animation clips with asymmetric swing knees, arm counter-swing, heel motion, slight torso movement. These are ground movement clips only; species-specific climbing, swimming, continuous aging, newborn/elder shape morphs, facial expressions, R2 and crowd draw batching remain separate work.

## Reproduce and verify

Run Blender 4.3.2: blender -b -t 4 --python build.py. Optional species numbers 6 through 10 after -- select a subset. The script outputs five .blend sources, ten GLB packs, five registry JSONs, full contact sheets and actual close PBR renders. Copy packs into qa/godot/packs and registry into qa/godot/registry, run Godot 4.8 headless import and the two probe scripts, then python qa_manifest.py. The final manifest captures exact payload hashes; the normalized runtime registry must use each actual geometry/bounds and pack hash.

GLB clips retain actor-local channels. Godot importer can add rest tracks for other actor roots. During independent extraction, duplicate the selected exact clip, drop nonmatching tracks, trim root prefix on matching paths, and attach actor-owned AnimationPlayer root_node '..'. Verified extractor in qa/godot/extract_probe.gd. No cross-actor dependency.

The structural audit re-welds exported R0 garment positions and tests that each woven outer surface is one connected closed manifold (every triangle edge twice); also checks root transforms, texture palette factors, vertex color/skin attributes, exact triangle counts, unique geometry and animation targets. Mobile performance still requires physical-device profiling; these are authored detailed strategy models, not scanned photorealistic portraits.
