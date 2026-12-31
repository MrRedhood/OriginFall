# AG-A09 — mixed-pack original static far tiers (future only)

All 22 remaining non-admitted, originally over-cap roles declared in the prior
bird-overcap manifest were generated. These are **authored static far-tier
leaves**, not skinned near actors. One is the original butterfly; 21 are
fictional species already present in the library. No new creature or source
model, active V1 roster entry, runtime staging, archive removal, or game claim.

- All 5 immutable original GLBs match their SHA256, Git blob SHA1 and length
  from the prior audit. Existing 482 original nodes, 75 mesh nodes,
  25 skins (382 joint bindings), all materials/accessors/UV/color/animation
  tracks and complete logical binary prefix are unchanged. The only original
  node/scene list changes are exact appended sibling references.
- Pinned Blender 4.3.2 generated distinct `<id>_R2_mobile_v1` using canonical
  source mesh and decimation from authored R2. All 22 are 148 triangles:
  3,946 → 3,256 (−690; 17.49%), max ground drift 0.014260 m.
  Source packs 11,741,464 B → isolated derivatives 11,884,664 B.
- Raw geometry verification: 22 accepted / 0 blocked, no degenerate
  triangles, bad UVs or fabricated weights. 10 deliberate tamper cases reject.
  Deterministic repeat: 5 derived GLBs and checked receipt byte-identical.
- Godot 4.8 gl_compatibility actual importing source and derivative:
  `AG_ANIMAL_MIXED_STATIC_FAR_GODOT_IMPORT checks=171528 failures=0 roles=22 original_meshes=75 native_clips=115 moving_near_clips=115 original_cpu_skin_samples=151536`.
  Every original near clip moves and CPU sampled poses agree. Every original
  imported mesh, material, transform, rig and authored track remains intact;
  new mobile nodes have no skin or original bone animation inheritance.
- Together with prior independently verified missing-tier cohorts (29 native
  skinned replacements) and domestic-bird overcap cohort (16 native skinned
  alternatives), this closes derivation evidence for all 67 missing/over-cap
  original roles outside already approved mobile selection. Three other
  non-admitted original R2s were already under cap; no unapproved role is
  activated by any of these receipts. Physical Android certification pending.

## Reproduce

From repository root with full exact original source packs:

```sh
blender -b -t 2 --python antigravity/tools/ag_animal_mixed_static_r2.py -- --repo-root . --out-dir /tmp/animal_static_far --check-expected
python antigravity/tools/ag_animal_mixed_static_r2.py --repo-root . --out-dir /tmp/animal_static_far --verify
python antigravity/tools/ag_verify_animal_mixed_static_r2_negatives.py --repo-root . --out-dir /tmp/animal_static_far
```

Create a separate minimal Godot 4.8 project using gl_compatibility with actual
source and generated GLBs copied into `res://source` and `res://future`
respectively, and receipt.json copied to `res://animal_case.json`; copy the
Godot verification script into that project as check.gd. Import using
`godot --headless --path <scratch> --editor --import` and execute
`godot --headless --path <scratch> --script res://check.gd`. Do not mix with the
active Android export. GLBs are reproducible outputs, not checked-in binaries.
