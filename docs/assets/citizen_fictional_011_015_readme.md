# OriginFall citizen art revision — SPC-000011–SPC-000015

This v2 Blender visual refinement replaces exactly the 40 existing citizen archetypes; it does not add primary citizen IDs, species, biology, identity, naming, family mechanics, or simulation authority. It retains the original Frostbound, Aerie, Noctari, Verdant Mycari and Astral Nomads adult male/female and child male/female designs, each with two independent visual variations. Children remain fully clothed, with juvenile body/head, shorter limb and feather proportions. Visual morphology is illustrative and is not a newly established biological canon. OriginAI retains authoritative names, IDs and individual attributes.

## Art and engineering

- Contiguous tailored sleeve and trouser geometry across elbow/knee articulation, normalized soft skinning between existing 18 joints, integrated torso rings and distinct adult shoulder/waist/hip proportions.
- Unified sculpted head geometry, shaped cheeks/jaw/nose, inset almond eye surface, iris/pupil and eyelid detail, ear contours, subtly integrated hairline and hand/finger outlines.
- Original shared vertex palette plus two real packed 256×256 atlas textures, diffuse albedo weave/skin/leather/natural pattern and micro-normal detail. One dielectric PBR material per species pack with explicit roughness and UV/tangent data. No external texture dependency.
- Frostbound insulating cowl, clothing and broad boots; Aerie layered feathered forelimb geometry and crest; Noctari enlarged eyes, cheek pigmentation and shielded hood; Verdant Mycari shaped fungal-inspired ornament and textured hues; Astral Nomads padded travel apparel and compact pack. These are preserved visual motifs, not new biological or gameplay claims.
- Two bounded R0 motion clips, `<ID>__idle` and `<ID>__walk`; forelimb feathers follow existing arm bones. R1 is static simplification for population-heavy views, not an independently animated model.
- Five editable .blend files and five independent .glb packs at the established private repository paths. No new actor naming or registry path conventions. The exact 40 stable actor root IDs and R1 node suffixes are unchanged.

## Android integration

R0 is a **near inspection tier** only, not an appropriate default for all inhabitants. Use bounded visible R0 actors and R1 for ordinary/distant views. This avoids increasing primary model count. The packs have original embedded textures (256² each); source .blend files are not game runtime resources. GLB scene import creates one global AnimationPlayer per species pack; detach selected actor root and copy only matching actor-prefixed clip tracks, rebasing `<ID>/Skeleton3D:bone` to `Skeleton3D:bone` as before. Do not retain other actors or cross-actor dependencies. Source rig roots retain the prior 18-bone contract and independent clip naming.

These are more detailed, smooth models for a mobile strategy game, not photoreal human scans. The asset update itself does not measure frame rate on 3 GB physical Android devices. Static R1, no new R2 meshes, no face/flight/hatching animations, and no new gameplay rules. Existing species identities and motion semantics remain unchanged.

## Rebuild / verification

From checkout root, `blender -b -t 2 -P assets/authoring/citizens/create_fictional_citizens_011_015.py -- "$PWD"` regenerates only this species range. `python tests/verify_fictional_citizens_011_015.py` inspects actual binary glTF buffers (triangle counts, rig locality, normalized blended weights, real nonwhite vertex colors, UV and tangents, real embedded PNG image pixels, clip locality and hashes). No third-party Python dependency.

`blender -b -t 2 -P assets/authoring/citizens/verify_fictional_citizens_011_015_blender.py -- "$PWD"` reopens the editable source, checks packed original texture pixels and skinning, evaluates actual vertices at walk frames and validates bounded joint-edge deformation. Godot test `tests/verify_fictional_citizens_011_015.gd` expects copies of the five exact GLB files and manifest.json in a minimal compatibility-renderer test project: editor headless import, scene instantiate, detached per-actor idle/walk pose sampling and real GPU-facing material/vertex-weight inspection. The review contact sheets are rendered from actual .blend source geometry, not independent concept art.
