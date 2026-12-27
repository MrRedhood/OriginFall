# OriginFall animal realism revisions

Stable IDs and primary counts preserved. Art revisions are separately tracked; visual checks are not performance guarantees.

## Wild marine revision
- 10 adult FAU models, actual before/after [sheet](../../assets/qa/wildlife_aquatic_037_001_realistic_before_after.jpg), [LOD sheet](../../assets/qa/wildlife_aquatic_037_001_realistic_lod_contact.jpg), [manifest](../../assets/qa/wildlife_aquatic_037_001_realistic_manifest.json), [Godot motion evidence](../../assets/qa/wildlife_aquatic_037_001_realistic_godot_motion.json). Same canonical runtime pack path, bind rests and native clip names. No new primary count.

## Juvenile refinement batches 001–003 (13 existing age visuals)
Revised cattle/sheep/Asian elephant, lion/tiger/wolf/fox/bear, horse/donkey/buffalo/cat/goat juvenile art. All original identities, rig hierarchy/rest transforms/inverse-bind, existing native clip names and action mapping preserved. Verified updated per-ID mobile SHA and measured growth ratios. Detailed near meshes 2,794–3,000 triangles, district bounded; optional HQ kept separate. Actual per-variant before/after, poses, mesh/native verification under `assets/qa/fauna/juveniles/refined/`. No additional species or primary count. Remaining seven verified revisions will be published separately.

## Juvenile refinement batches 004–005 — all 20 age variants revised
7 additional existing ages (puppy, piglet, giraffe, zebra, reindeer, red deer, African elephant). Repaired actual African calf missing flank surface, eight of eight former gap rays now hit exterior. Total 20 editable Blender source models, 40 mobile/HQ GLBs, 494 actual Godot motion checks from 247 clips in two quality levels, source/geometry/pose renders verified. Sampled severe (>2×) edge stretch observations 7,311→838 (88.5% reduction); worst 9.1204→2.8911. Puppy unhelpful skin change rejected rather than introducing regression. Original joint transforms, hierarchy, inverse binds, native clips and canonical identities exactly preserved. See [summary](../../assets/qa/fauna/juveniles/refined/juvenile_refinement_summary.json). Representative detailed game art, not perfect photo-realism. Raw combined mobile textures 100 MiB if all resident; stream selectively. No primary count increase or physical Android claim.
