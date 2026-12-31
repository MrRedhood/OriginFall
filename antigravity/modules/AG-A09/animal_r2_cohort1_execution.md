# Living-animal LOD reconciliation and future skinned R2 cohort 1

**Exact source:** 21f1f3921460e25b6f1635fbbe91f3dc2c4ec597. Read-only full profile reconciliation, pinned Blender 4.3.2 (2 threads), raw binary verification and real Godot 4.8 gl_compatibility import. No source asset, existing derivative, rig, animation, registry, active V1 roster, runtime staging or wildlife/gameplay owner was edited.

## Full primary animal profile reconciliation

The historical 156 primary profiles are **96 FAU + 60 PAN**. Every original R0/R1 role was present, across **90 actual source GLB packs** checked against exact immutable Git blob IDs. Original R2 status was **109 present** (102 above the 150-triangle target, 7 valid) and **47 missing**. Original tier count is not equivalent to runtime low-poly readiness.

Against the actual pinned existing V1 derivative root and unchanged original approved-pack roles, the compact approved roster is **96 actual roles**: **86 primary + 10 juvenile**, including the separately approved original starfish role. Every approved actual R1 is <=500 triangles and every R2 <=150, with zero bad skin vertices, degenerate triangles or bad UV accessors in those tiers.

| Approved compact geometry | Actual aggregate triangles |
|---|---:|
| R0 archival tier | 151,538 |
| R1 | 40,256 |
| R2 | 14,140 |

The remaining **70 primary profiles outside the approved compact roster** contain 29 actual missing original R2 roles, 38 existing over-cap original R2 roles, and 3 valid original R2 roles not admitted. All 70 original sources were accessible and inspected. The checked [full reconciliation](animal_lod_profile_reconciliation.json) records each exact source Git blob and SHA-256, original R0/R1/R2 geometry counts/quality, selected approved evidence and all 10 juvenile approved rows. Its second independent read-only run reproduced the file byte-for-byte.

## Future-only skinned cohort 1 execution

Selected exactly 13 of the 29 missing, non-admitted original roles: African and Asian elephants, African lion, Bengal tiger, polar bear, giant panda, giraffe, zebra, wildebeest, Cape buffalo, domestic donkey, mule and domestic cat. They are genuine real wildlife/managed species with actual shared skin rigs, material atlas/UV0 and exactly 15 native animation clips each. No already-approved V1 role or valid original R2 is duplicated.

- **13/13** skinned future R2 roles verified; **0 blocked**. Canonical original R1 geometry **4,760 → 1,930** R2 triangles (2,830 fewer, **59.45%** reduction); all new R2s **148–149** triangles within 150.
- Exact source GLB bytes and all original logical binary prefixes, mesh/UV/accessor records, materials/images, skin joint IDs, inverse-bind matrices and all 15 original animation clips unchanged. The only original scene hierarchy addition is the necessary new R2 sibling reference under the existing R1 parent. All new R2 nodes retain exact original transform and skin binding, with future_reference_only metadata.
- The canonical decimator derives new topology and corresponding normalized weights/UVs from the original R1 (not an identical per-vertex R1 weight layout, impossible for new topology). Every new raw role has zero degenerate triangles, bad UV accessors, or bad skin vertices. **Zero nearest-donor unweighted repairs** were allowed; source weights are not fabricated, and original R0/R1 weights remain byte-identical.
- Same original material and full UV0/normal/joint/weight channel coverage. Existing scale-aware silhouette and ground guards pass; measured worst ground-contact difference **0.043568 m**. No physical placement/performance guarantee.
- **13 source packs 22,855,688 bytes → 23,080,288 bytes** future-only (+224,600 bytes). New derivative binaries are not duplicate-committed or added to normal Android export. The immutable sources plus manifest/script/receipt are the durable reproducible representation.

The [cohort1 manifest](animal_r2_cohort1_manifest.json) pins the exact original IDs, file SHA-256 and Git blob, original geometry, bone counts and 15 native clips. The [verified receipt](animal_r2_cohort1_receipt.json) records exact new output hashes/sizes, source-prefix and unchanged rig/animation proofs, per-role bounds, triangle counts and quality.

## Reproduce

Run with the complete original source tree and existing exact approved V1 geometry root:

```bash
python3 antigravity/tools/ag_animal_lod_reconcile.py --repo-root . \
  --revision 21f1f39 --geometry-root /path/to/v1-geometry \
  --output /tmp/animal_lod_profile_reconciliation.json
cmp /tmp/animal_lod_profile_reconciliation.json \
  antigravity/modules/AG-A09/animal_lod_profile_reconciliation.json
blender -b --factory-startup --threads 2 --python-exit-code 2 \
  --python antigravity/tools/ag_blender_generate_animal_r2_cohort1.py -- \
  --repo-root . --manifest antigravity/modules/AG-A09/animal_r2_cohort1_manifest.json \
  --out-dir /tmp/ag_animal_r2_cohort1_out --check-expected
python3 antigravity/tools/ag_verify_animal_r2_cohort1.py --repo-root . \
  --manifest antigravity/modules/AG-A09/animal_r2_cohort1_manifest.json \
  --cohort-root /tmp/ag_animal_r2_cohort1_out --check-expected --negative-tests
```

Actual final markers:

- AG_ANIMAL_LOD_RECONCILED profiles=156 approved_actual=96 approved_primary=86 outside=70, exact per-status counts above, no failures; repeat receipt byte-identical.
- AG_ANIMAL_R2_COHORT1_VERIFIED verified=13 blocked=0 live_promotions=0
- AG_ANIMAL_R2_REPRODUCIBLE_BYTE_IDENTICAL=13 receipt=identical across independent canonical Blender builds.
- AG_ANIMAL_R2_COHORT1_BINARY_QA verified=13 blocked=0 failures=0
- AG_ANIMAL_R2_COHORT1_NEGATIVE_QA checks=9 failures=0 (altered source blob, duplicate role, original tier target, removed clip in manifest, original substituted for derivative, changed original R1 mesh, removed new skin, removed new weights and removed original clip).
- AG_ANIMAL_R2_COHORT1_GODOT_IMPORT checks=101305 failures=0 roles=13 native_clips=195 moving_clips=195 cpu_skin_samples=89595: actual original and future Godot imports, exact original R0/R1 vertex/index/UV/bone/weight arrays, material, rest/bind poses and all authored-animation imported track keys; all 195 actual native clips evaluated at three times, original R1 samples unchanged and every derived R2 clip exhibits actual moving finite CPU skin vertices with normalized weights. **308 original bone bindings** across the 13 packs are preserved.

Independent Godot scratch test:

```bash
repo=$(pwd)
cohort=/tmp/ag_animal_r2_cohort1_out
qa=$(mktemp -d)
mkdir -p "$qa"/{source,future}
python3 - "$repo" "$cohort" "$qa" <<'PY'
import json,shutil,sys
from pathlib import Path
repo,cohort,qa=map(Path,sys.argv[1:])
receipt=json.loads((cohort/"animal_r2_generation_receipt.json").read_text())
for r in receipt["packs"]:
    shutil.copyfile(repo/r["source_path"],qa/"source"/r["output_filename"])
    shutil.copyfile(cohort/r["output_filename"],qa/"future"/r["output_filename"])
shutil.copyfile(cohort/"animal_r2_generation_receipt.json",qa/"animal_case.json")
shutil.copyfile(repo/"antigravity/tools/ag_verify_animal_r2_import.gd",qa/"ag_verify_animal_r2_import.gd")
PY
printf 'config_version=5\n[application]\nconfig/name="AG animal R2 scratch"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$qa/project.godot"
godot --headless --path "$qa" --editor --import
godot --headless --path "$qa" --script res://ag_verify_animal_r2_import.gd
```

## Boundaries

Of the 70 primary profiles outside approved compact geometry, 13 missing original R2 roles now have verified future-only alternatives; 16 original-missing roles and 38 original over-cap roles remain without this new future verification. Three already-valid original R2s remain unadmitted. No profile is promoted to a live gameplay or Android roster solely from this art proof. No archive deletion, original rewrite, live scene/agent changes or physical-device FPS/PSS/thermal claim.
