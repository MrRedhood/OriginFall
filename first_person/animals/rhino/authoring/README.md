# FAU-000019 white rhinoceros — original-ID first-person variant

Uses only the exact original Rhino master from `Rhinoceros_RIGGED.blend` and the exact current repaired `Rhinoceros_SKIN_REPAIRED.blend` rig, not an unrelated substitute. Reconstruct both transport manifests and verify every part and overall hash. City-builder sources and gameplay remain unchanged.

The detailed master retains all 109,230 vertices / 218,412 triangles, 12 anatomical components, 25 original repaired bone rest matrices, 15 preserved NLA tracks and 3,750 exact source action curves. Original skin weighting exhibited severe discontinuities (16.64x stretch in actual preliminary sampled motion). A continuous torso/leg/paw scheme with smoothed original anatomical head/ear weights and soft neck/tail transitions protects the rigid horns while retaining ear animation. Independent source/rig comparison and master/runtime pose QA are required.

Species-specific visual finish: rounded shoulder hump and more squared lip, modest cupped ear sculpt, recessed nostril detail, small glossy original eye/iris/pupil components, three toe keratin regions, fine irregular grey hide and distinct muted keratin horn texture. Direct vertex-color material uses the original multiply atlas's color factor to avoid exporter color drift. This remains an authored game asset, not a photoreal scan.

Three actual runtime GLBs are independently decimated per connected anatomy component with four normalized weights maximum. 23k/7k/1.7k triangle ceilings and 1024/512/256 texture ceilings. Original strategy-scale mobile asset stays the default; the close tier is only for bounded individual inspection. No physical Android FPS or game integration is claimed.
