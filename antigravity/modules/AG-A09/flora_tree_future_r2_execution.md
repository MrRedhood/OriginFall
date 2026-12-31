# AG-A09 — primary flora actual reconciliation and geometric tree alternatives

This is **future geometry evidence only**. All 271 primary flora IDs already
exist in V1 natural-support manifests. No active policy, stage, roster,
source GLB, ecology, material, harvest behavior or new species changed.

## All primary flora

- Exact 271 PLT profiles and 27 original source packs, all SHA256/length
  matched the existing V1 core manifest and all calculated Git blob SHA1s
  independently matched the immutable source tree during execution.
- All 271 already have authored R0, R1 and R2; no original R2 missing and
  no original R2 above 200 triangles. All R1 are clean and ≤300.
- Actual V1 low-far policy approves 95 of 271 primary R2s (100 of 293 total
  when 22 secondary crop IDs included). The 176 primary non-approved far
  roles include 161 cards with ≤6 triangles and 15 other authored geometry
  not admitted by existing policy. Tiny cutout cards are still preserved,
  not mislabeled as missing. Existing active R1 behavior remains unchanged.
- Existing approved project gate: geometric R2 ≤200 triangles, >6, ≤75%
  R1 triangle count, same materials, height ratio .85–1.15, horizontal
  extent ratios .65–1.35, ground drift ≤12% former source height.

## Separate prospective geometric tree cohort

20 original tree R1s with explicitly rejected authored card R2s were
selected from four immutable packs: Wild_Fruits_Flora_001/002/003 and
Nut_Trees_Flora_004. Pinned Blender 4.3.2 canonical simplification accepted
19 and rejected one (Pecan PLT-000033, strict original material/UV range).
No relaxation or remapping of its texture. 156 other non-approved roles were
not attempted in this cohort. The original six-triangle card remains
available but unapproved in all 20.

- 19 versioned `<id>_R2_mobile_v1` static geometry nodes, 99–199 triangles;
  4,158 original R1 triangles → 3,057 future R2 triangles (−1,101, 26.48%)
  compared to the original R1, not the smaller authored card. Max ground
  drift 0.102389 m within existing project-relative guard.
- 240 original mesh nodes (including growth, damage and original authored
  R2 roles), original transforms/UVs/materials/textures, original logical
  binary prefix and hierarchy preserved. Original packs 10,249,904 B →
  isolated derivatives 10,473,580 B. No generated skin or native motion.
- Future static geometry can use the **existing procedural wind shader**
  just as approved geometric R2 can. This is a meaningful compatibility
  test, not an activation or synthetic wind/animation claim. Actual Godot
  4.8 gl_compatibility imported both originals and derivatives:
  `AG_TREE_FUTURE_GODOT_IMPORT checks=2223 failures=0 roles=19 original_meshes=240 wind_surfaces=38`.
  Tested actual original and future texture/opaque/cutout material identity,
  existing procedural wind and seasonal material parameters, exact 12.5
  m/s and 17s weather update, and per-geometry shader bounds. Existing
  vegetation_motion.gd SHA256
  d794ccd2d7dc2e78dce01374ebef59d322457b0c2d90e8be09f48300c9f1ee4e;
  existing vegetation_wind.gdshader SHA256
  d9d914b13db829b15d75cde622fcd70b044f394e32f6aaa4252d0e5c619fd72f.
- Full raw 19 accepted / 1 precise blocked, 10 tamper tests rejected.
  Complete repeated Blender four derivatives + receipt byte-identical.
  Physical Android render timing, future-stage export and APK not tested.

## Reproduce

```sh
python antigravity/tools/ag_flora_tree_future_r2.py --repo-root . --out-dir /tmp/flora_audit --reconcile
cmp /tmp/flora_audit/flora_primary_lod_reconciliation.json antigravity/modules/AG-A09/flora_primary_lod_reconciliation.json
blender -b -t 2 --python antigravity/tools/ag_flora_tree_future_r2.py -- --repo-root . --out-dir /tmp/flora_future --check-expected
python antigravity/tools/ag_flora_tree_future_r2.py --repo-root . --out-dir /tmp/flora_future --verify
python antigravity/tools/ag_verify_flora_tree_future_r2_negatives.py --repo-root . --out-dir /tmp/flora_future
```

Use a separate minimal Godot project with rendering_method gl_compatibility.
Copy exact original and generated GLBs respectively to `res://source` and
`res://future`; copy receipt.json, the unchanged vegetation_motion.gd and
vegetation_wind.gdshader into project root. Copy the verifier
ag_verify_flora_tree_future_r2.gd to check.gd. Run
`godot --headless --path <scratch> --editor --import` and
`godot --headless --path <scratch> --script res://check.gd`.
No original or derivative GLB checked in by this change.
