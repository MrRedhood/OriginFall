# Living-animal authored over-cap R2 — future domestic bird mobile cohort

**Pinned source:** 21f1f3921460e25b6f1635fbbe91f3dc2c4ec597. Exact original Git blob/SHA/byte-size verified, canonical Blender 4.3.2 (2 threads), independent GLB and actual Godot 4.8 gl_compatibility checks. This is a separate future-only art pipeline, not a replacement of the original R2 or a new live animal roster. No cohort1/2 missing-tier tools, manifests or receipts, original files, approved V1 geometry, runtime stage or gameplay authority changed.

## Selected and deferred scope

The [156-profile reconciliation](animal_lod_profile_reconciliation.json) found 38 original over-cap R2 primary roles outside the compact approved roster. These split into:

- **16 genuine domestic managed bird roles**: turkey hen/tom/poult, goose female/gosling, quail adult/chick, guinea fowl adult/keet, pigeon adult/squab, peahen/peacock, ostrich, emu and Muscovy duck. Each is a homogeneous single-native-skin source with 14–17 authored native clips, baked RGBA vertex color, UV0 and healthy original R2 geometry (194–196 triangles). Exact original R2 was the derivation input, never the R1 or a fictional model.
- **22 deferred non-admitted far roles** in five mixed priority packs: 21 fictional plus the real pollinating butterfly. The independent raw source audit confirms all 22 original R2s intentionally have no skin even though their shared packs contain several skins and animations for other roles. A separate mixed-pack static hierarchy/clip preservation proof is needed; no skin or animation is invented for these static far roles. Their exact source Git blob/SHA and measured rig/clip status are recorded in the manifest. This is a separate scope, not a claim that those roles cannot be safely optimized.

## Verified result

- **16/16** selected domestic birds have distinct versioned future **R2_mobile_v1** roles, 0 blocked. All new roles are exactly **148 triangles**, within 150. Original authored R2 aggregate **3,132 → 2,368** triangles for the future alternatives (764 fewer, **24.39%** reduction). Original R2 remains unmodified.
- All **48 original R0/R1/R2 mesh roles** and all original logical binary prefixes, original vertex/index/UV/normal/color/skin arrays, material/image objects, skin joint bindings/inverse bind matrices, all original clip keys and original transforms preserved. Only the new mobile sibling reference is appended to the original hierarchy.
- Existing authored RGB/opaque-alpha and UV/weight channels retained. The new canonical topology derives valid normalized weights/UV/color from the original R2; original weights remain byte-identical. Zero nearest-donor unweighted repairs allowed, no new rig or clip. Newly appended canonical RGBA alpha is set exactly 1.0, preserving the original opaque semantics and preventing previously measured Godot 8-bit near-opaque truncation. No original or RGB bytes are altered.
- All scale-aware silhouette and alignment checks pass; measured original/new raw ground contact difference is **0.0 m for all 16**.
- Original source packs total **8,013,948 bytes**, future-only derivatives **8,184,848 bytes** (+170,900 bytes). No duplicate future binary packs are committed or put into the Android stage. The original source GLBs, exact manifest, checked receipt and tool are the durable reproducible representation.

The [manifest](animal_overcap_birds_manifest.json) records the exact selected source/target, all original tier counts, native clip/bone identities, and 22 deferred source audit records. The [receipt](animal_overcap_birds_receipt.json) records exact future file output pins, per-role bounds, original prefix/skin proof, material/channel/color ranges and mobile geometry quality.

## Reproduce and verify

```bash
blender -b --factory-startup --threads 2 --python-exit-code 2 \
  --python antigravity/tools/ag_blender_generate_animal_overcap_birds.py -- \
  --repo-root . --manifest antigravity/modules/AG-A09/animal_overcap_birds_manifest.json \
  --out-dir /tmp/ag_bird_mobile_out --check-expected
python3 antigravity/tools/ag_verify_animal_overcap_birds.py --repo-root . \
  --manifest antigravity/modules/AG-A09/animal_overcap_birds_manifest.json \
  --cohort-root /tmp/ag_bird_mobile_out --deferred-source-root . \
  --check-expected --negative-tests
```

Actual final markers:
- AG_ANIMAL_OVERCAP_BIRDS_VERIFIED verified=16 blocked=0 deferred=22 live_promotions=0
- AG_ANIMAL_OVERCAP_BIRDS_REPRODUCIBLE_BYTE_IDENTICAL=16 receipt=identical
- AG_ANIMAL_OVERCAP_BIRDS_BINARY_QA verified=16 blocked=0 deferred=22 failures=0
- AG_ANIMAL_OVERCAP_DEFERRED_AUDIT roles=22 exact_packs=5 unskinned_far_roles=22 failures=0
- AG_ANIMAL_OVERCAP_BIRDS_NEGATIVE_QA checks=10 failures=0: forged source blob, duplicate target, replacement of original rather than versioned role, removed manifest clip, original substituted for future, altered authored R2 mesh binding, removed future skin, removed baked color, removed original clip and near-opaque alpha all rejected.
- AG_ANIMAL_OVERCAP_BIRDS_GODOT_IMPORT checks=130517 failures=0 roles=16 native_clips=239 moving_clips=239 cpu_skin_samples=118551. All actual original R0/R1/R2 import arrays, original skeleton/rest/binds and authored animation track keys retained. All **239** native clips observed moving the valid skinned versioned mobile role. **218** original bone bindings preserved.

Godot scratch import (same exact source and future geometry in distinct dirs):

```bash
repo=$(pwd)
out=/tmp/ag_bird_mobile_out
qa=$(mktemp -d)
mkdir -p "$qa"/{source,future}
python3 - "$repo" "$out" "$qa" <<'PY'
import json,shutil,sys
from pathlib import Path
repo,out,qa=map(Path,sys.argv[1:])
receipt=json.loads((out/"animal_overcap_generation_receipt.json").read_text())
for r in receipt["packs"]:
    shutil.copyfile(repo/r["source_path"],qa/"source"/r["output_filename"])
    shutil.copyfile(out/r["output_filename"],qa/"future"/r["output_filename"])
shutil.copyfile(out/"animal_overcap_generation_receipt.json",qa/"animal_case.json")
shutil.copyfile(repo/"antigravity/tools/ag_verify_animal_overcap_birds_import.gd",qa/"ag_verify_animal_overcap_birds_import.gd")
PY
printf 'config_version=5\n[application]\nconfig/name="AG bird mobile scratch"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$qa/project.godot"
godot --headless --path "$qa" --editor --import
godot --headless --path "$qa" --script res://ag_verify_animal_overcap_birds_import.gd
```

## Cumulative boundary

Of 70 primary profiles outside approved compact geometry, the 29 originally missing roles (prior animal cohorts 1–2) and 16 authored over-cap birds (this cohort) now have **45 verified future-only geometry alternatives**, while 22 over-cap static mixed-pack roles remain separate/deferred and 3 already-valid original R2s remain unadmitted. No gameplay ownership, stage, roster, asset registry, physical device test or claimed live frame-rate improvement follows merely from preparing these geometry alternatives.
