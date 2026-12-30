# FAU-000001 African elephant — independent first-person close-detail variant

This is an upgrade to the existing canonical ID, not a new animal. The city-builder originals remain unchanged. The source master and repaired animation rig are rehydrated with exact SHA-256 checks.

- Authoring master retains all 113,468 original vertices / 226,848 triangles and 22 anatomical connected components, now with continuous torso/leg/trunk/tail weighting. The exact 21 original bone rest transforms, 15 NLA clips, and 3,150 original animation curves remain unchanged.
- The visual pass softens the original regular radial ear folds, adds gently irregular membrane edges, small eye-lid shaping and brown iris material, tighter nostril tips, muscular relief, fine cellular hide relief and subtle tusk grain. The original gray-brown palette and ivory tusks remain. This is not a photorealistic scan.
- Runtime R0/R1/R2 target 22,000/7,000/1,700 triangles and 1024/512/256 square texture sizes. Each LOD preserves all 22 anatomical pieces and four normalized weights maximum; no new skeleton.
- The close tier is optional and only meaningful for nearby individually inspected animals. Existing Android strategy-scale tiers must remain the default. No physical Android FPS, memory or integration claim is made.
- See `candidates/qa` after CI publishes. Independent GLB inspection, actual Blender sampled pose tests and Godot GL compatibility import/animation checks must all pass.
