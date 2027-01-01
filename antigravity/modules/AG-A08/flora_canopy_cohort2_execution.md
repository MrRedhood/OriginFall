# AG-A08 — canopy cohort 2 executed with source-preserving geometry proof

The exact Antigravity proposal at `6710151adf2e059144492c370ba0aad0bb70fee6`
was reproduced from its pinned historical 271-primary-flora reconciliation.
The proposal's 8 original GLB byte lengths, SHA-256 and Git blob hashes were
independently verified. The original manifest unit regression passed 1/1.

## Results

Pinned Blender 4.3.2 prepared **32 of 39** explicitly proposed geometric canopy
far roles across all eight packs. Accepted roles have 113–199 triangles:
6,966 current R1 triangles → 5,131 candidate R2 triangles (26.34% reduction).
Comparison is against actual approved/current R1, **not** against smaller
rejected authored cutout cards. The geometry is candidate-only; no ecology,
resources, natural packing, active policy, source assets or roster modified
by this evidence.

All 480 original mesh nodes and exact original source binary prefixes,
hierarchy/transforms, UVs, textures/materials, and original R0/R1/R2/growth/card
geometry are preserved. The eight source packs are 21,450,888 B; candidate
derivatives are 21,794,756 B (+343,868 B). Each accepted far role is an explicitly
versioned static sibling `<id>_R2_mobile_v1`, with exact original material
signature, bounds and no generated rig. No additional texture/image created.

The remaining 7 roles are blocked, not silently relaxed:

- Original material/UV range: PLT-000036, PLT-000039, PLT-000154,
  PLT-000156, PLT-000157, PLT-000166.
- Bounds guard: PLT-000119.

The full independent binary audit returned
`AG_CANOPY_C2_BINARY_QA 32 blocked 7 failures 0`. A second pinned Blender run
produced all eight derivative binaries and receipt **byte-identically**.
Receipt SHA-256: `93d5ede51a1113bcec0f13f380ea21a761ba1a71abe3106717502112ec5ad998`.

Actual Godot 4.8 gl_compatibility imported both original and future packs:
`AG_TREE_FUTURE_GODOT_IMPORT checks=3977 failures=0 roles=32 original_meshes=480 wind_surfaces=64`.
Verification checks original and future texture/opaque/cutout material identity,
wind and seasonal material parameters, exact 12.5 m/s and 17 s weather update,
and each actual variant's shader bounds. Existing shader and motion owner
remain byte-identical to prior proofs. No physical Android FPS/memory or
runtime installation claimed.

## Reproduction

```sh
python antigravity/tests/test_ag_a08_flora_cohort2_manifest.py -v
blender -b --factory-startup --threads 2 --python-exit-code 2 \
  --python antigravity/tools/ag_generate_canopy_cohort2.py -- \
  --repo-root . --out-dir /tmp/originfall_canopy2 --check-expected
python antigravity/tools/ag_generate_canopy_cohort2.py --repo-root . \
  --out-dir /tmp/originfall_canopy2 --verify --check-expected
```

Create an isolated minimal Godot compatibility project; copy the original and
generated cohort packs to `res://source/` and `res://future/`, copy the
generated receipt as `res://receipt.json`, and copy the unchanged
`world_generation/vegetation_motion.gd` and `vegetation_wind.gdshader` into its
root. Copy `antigravity/tools/ag_verify_flora_tree_future_r2.gd` as
`res://check.gd`. Import normally with Godot, then run
`godot --headless --path <project> --script res://check.gd`. No source or
future GLB checked in by this receipt.
