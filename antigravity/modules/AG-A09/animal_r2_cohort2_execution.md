# Living-animal future skinned R2 cohort 2 — remaining original missing tiers

**Exact source:** 21f1f3921460e25b6f1635fbbe91f3dc2c4ec597. Uses the independently repeated [full 156-profile reconciliation](animal_lod_profile_reconciliation.json) and exact canonical Blender 4.3.2 (2 threads), raw GLB verification and actual Godot 4.8 gl_compatibility import. No source, existing derivative, live roster, wildlife/gameplay owner, Android staging or prior cohort1 manifest/receipt changed.

The 16 remaining primary profiles with an original missing R2 outside the already approved compact roster are real wildlife/managed animal species: hippo, rhinoceros, Bactrian camel, dromedary, yak, mountain goat, ibex, snow leopard, lynx, moose, reindeer, hare, otter, crocodile, American alligator and draft water buffalo. Each exact source Git blob, source SHA-256, original R0 and healthy R1, shared skin, 15 native clips and bone/material/UV/weight signatures are pinned in the [cohort2 manifest](animal_r2_cohort2_manifest.json). All sources genuinely lacked R2; none repeats the approved V1 geometry or prior 13 future-only roles.

## Measured result

- **16/16** additional skinned future-only R2 roles, 0 blocked. Original R1 **5,311 → 2,373** future R2 triangles (2,938 fewer, **55.32%** reduction), all **148–149** triangles within 150.
- All original GLB data, logical binary prefixes, R0/R1/UV/skin weight/accessor records, material/image objects, skin joint IDs, inverse bind matrices and original clips unchanged. Only necessary new R2 sibling references appended to original hierarchy. New R2 uses original exact rig index and transform, with future-only metadata.
- New topology has canonical interpolated source UVs and normalized skin weights, not an identical layout to higher-detail R1. All new roles have zero degenerate triangles, invalid skin vertices and bad UV accessors. Zero nearest-donor unweighted repairs allowed. Same original material/UV/normal/weight channels retained; no rig or animation was invented.
- Original **401 bone bindings**, 240 native clips retained. All scale-aware source silhouette/pivot/ground checks passed; worst measured ground difference **0.095710 m** (FAU-000022), future-only not a live placement/physics certification.
- **29,237,536 source bytes → 29,491,648 future-only bytes** (+254,112 bytes). Generated binaries are not duplicate-committed, archived or staged into normal Android. Exact reproducible output pins are in the [checked receipt](animal_r2_cohort2_receipt.json).

## Verification

The existing cohort1 tools were narrowly generalized using explicit cohort 2 selection with disjoint pins. Default cohort1 regenerated its 13 future GLBs and prior receipt byte-for-byte, raw 13/13 and 9/9 negatives, and its actual Godot **101,305/101,305** checks, 195 moving clips, 89,595 CPU skin samples were unchanged.

Cohort2 markers:
- AG_ANIMAL_R2_COHORT2_VERIFIED verified=16 blocked=0 live_promotions=0
- AG_ANIMAL_R2_COHORT2_REPRODUCIBLE_BYTE_IDENTICAL=16 receipt=identical
- AG_ANIMAL_R2_COHORT2_BINARY_QA verified=16 blocked=0 failures=0
- AG_ANIMAL_R2_COHORT2_NEGATIVE_QA checks=9 failures=0
- AG_ANIMAL_R2_COHORT2_GODOT_IMPORT checks=125854 failures=0 roles=16 native_clips=240 moving_clips=240 cpu_skin_samples=110970

The actual Godot importer preserved exact original R0/R1 vertex/index/UV/skin weight arrays, material, skeleton rest/bind pose identities and imported animation track keys. All **240** actual original clips moved the future R2's finite normalized CPU skin vertices; original R1 samples remained identical. All negative cases from the previous cohort remain enforced.

Reproduction:

```bash
blender -b --factory-startup --threads 2 --python-exit-code 2 \
  --python antigravity/tools/ag_blender_generate_animal_r2_cohort1.py -- \
  --cohort 2 --repo-root . \
  --manifest antigravity/modules/AG-A09/animal_r2_cohort2_manifest.json \
  --out-dir /tmp/ag_animal_r2_cohort2_out --check-expected
python3 antigravity/tools/ag_verify_animal_r2_cohort1.py --cohort 2 --repo-root . \
  --manifest antigravity/modules/AG-A09/animal_r2_cohort2_manifest.json \
  --cohort-root /tmp/ag_animal_r2_cohort2_out --check-expected --negative-tests
```

Use the same Godot scratch recipe in [cohort1 execution](animal_r2_cohort1_execution.md), with cohort2 output folder and generalized verifier. The actual receipt identifies the cohort and expected role count; the earlier default stays cohort1.

## Cumulative missing-tier result

The checked original 156-primary-profile reconciliation found **86 approved primary compact roles**, 29 originally missing outside approved, 38 over-cap outside approved and 3 valid original R2s not admitted. Cohorts 1 and 2 now prepare **all 29 original-missing outside-approved primary roles**, with 0 blocked. Aggregate R1 **10,071 → 4,303** future R2 triangles (5,768 fewer, 57.27%), 435 original native clips and 709 bone bindings. Every actual clip was observed moving the new skinned R2 in Godot. These 29 remain future/reference-only, not admitted as live animals, and the 38 originally over-cap non-admitted roles remain a separate unfinished scope. No physical Android performance claim.
