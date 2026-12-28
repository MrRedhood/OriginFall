# Named magic visual references (MAG-001 through MAG-010)

Ten individually named visual references were supplied. This batch covers precisely those ten; the planning prose also mentions 54 magical professions, but it does not define 44 additional effects. No additional effect definitions, biological entities or gameplay abilities have been invented.

**Primary count: +1**. The separately authored Illuminated research folio (PMC-000256) has R0/R1 geometry and an actual rendered reference icon/profile. Nine other named queue references are cosmetic effect-only definitions, including three compositions using existing physical assets. There are ten VFX definitions in total when the folio's optional illumination is included. They are not additional physical primary IDs.

| Queue | Verified visual | Physical disposition |
|---|---|---|
| MAG-001 | VFX-MAG-001 illuminated symbols | PMC-000256 new bound research folio |
| MAG-002 | VFX-MAG-002 orbiting ley charge halo | Reuse PRS-000104 Solarium crystal |
| MAG-003 | VFX-MAG-003 rising restoration arcs | Effect only |
| MAG-004 | VFX-MAG-004 leaf and bloom shimmer | Effect only |
| MAG-005 | VFX-MAG-005 tapered water ribbon, droplets and ripple | Effect only; not actual fluid |
| MAG-006 | VFX-MAG-006 projected abstract glowing marks | Reuse PMC-000116 Aetherite survey hammer as example anchor; no added physical tool or physical engraving |
| MAG-007 | VFX-MAG-007 segmented ward ring | Effect only; intended exterior Ward Bastion reference |
| MAG-008 | VFX-MAG-008 symbolic floating grove spirit | Effect only; no character/NPC or species |
| MAG-009 | VFX-MAG-009 elixir shimmer | Reuse APE-000026 sealed bottle rack as cosmetic variant |
| MAG-010 | VFX-MAG-010 expanding mana surge pulse | Effect only |

Queue trigger descriptions are **intent only**, not actual native events. No effect is automatically connected to research, healing, harvest bonuses, water reserves, forging, wards, grove work, elixir storage or overload. Art cannot create, consume or modify state. All assets are outdoor/reference artwork or inventory icons, no explorable building interiors.

## Rendering and integration

Original editable Blender source is saved at assets/blender/magic/OriginFall_Magic_Visuals.blend. Each effect is a separately importable GLB with one exact standalone root, two or three named meshes and one combined source-authored clip named preview_motion. All source animation channels are preserved in a single synchronized glTF animation by the deterministic developer postprocessor; the postprocessor creates no new animation samples. Godot import duration is approximately two seconds. The folio's separate GLB has independent R0 and R1 roots and no runtime animation. Select the exact tier (not both).

Assets use opaque, double-sided PBR emissive meshes, not a particle system, fluid solver, dynamic lights, heavy transparency or large texture payload. For mobile strategy scale the effects use 108–360 triangles apiece, 2–3 independently animated mesh children and at most four shared palette materials per export. The folio uses 676 and 196 triangles. All ten effects plus the folio's two-tier GLB total 228,216 bytes. These are original illustrative game-scale effects, not photorealistic or volumetric effects. No physical Android FPS is verified. Do not eagerly load every magic asset on entering the world. Future event-driven preview presenter must load only an exact selected approved effect, respect a shared active-effect budget, stop/release it when hidden, and never infer a valid gameplay trigger from this catalog.

The source/GLB/clip/anchor/relative-scale/icon mapping and SHA256 checksums are in magic_visuals_manifest.json. Existing physical anchor GLBs were fetched from the actual repository, and exact R0/R1/R2 mesh IDs inspected and their R0 used in the actual Blender compositions. Manifest anchor scales are art-preview composition parameters, not gameplay dimensions or simulation values.

The actual rendered folio icon and ten effect reference thumbnails share one compact atlas. Only the new folio is added to the ordinary player profile and icon search catalog; VFX IDs are listed separately to avoid double-counting. To apply the additive profiles/icon bindings after copying the verified payload, run assets/authoring/magic/apply_magic_profiles.py <repository-root>. The helper checks collisions and rebuilds the current reference search. The ten effect cells remain developer/reference metadata until a dedicated magic preview interface is authorized. Do not stage all GLBs automatically or fabricate gameplay-trigger availability.

## Evidence

- 554 binary checks of exact hierarchy, SHA, mesh/material budgets, nonconstant animation channels, source sample timing, unique complete effect geometry, and actual anchor pack mesh names.
- 118 reopened Blender-source checks, including actual mesh validity and moving transforms over the authored frames.
- 269 Godot 4.8 Compatibility headless checks, actual import and sampled motion for all ten synchronized clips, independently placeable new folio R0/R1, exact three reused anchor identities, profile/search and icon pixels.
- 941 assertions total; additionally verified 11 distinct nonempty icon cells and additive profile/idempotence preservation (241 prior PMC rows, 405 icon rows, 19 icon packs; only one new primary profile).
- Actual source rendering of two frames per effect, including three existing anchor compositions and folio-only icon. Not a mockup. Initial duplicate faces fixed; revised arcs and abstract tool glyphs reviewed.
- Physical Android performance, real simulation magic activation and any additional unnamed effects remain unverified/unimplemented.

See assets/qa/magic/magic_visuals_gallery.jpg and magic_visuals_verification.json. The Godot regression runner stages a scratch project using exact current game profile scripts and only the selected reference packs, without changing the real repository or saving gameplay state.
