# AG-A09 cohort 4 — versioned mobile derivatives for authored over-cap R2

**Pinned source:** tree `332718b556f7c56aeeb6cd1c5b6eaca839514f01`; exact original legacy transport GLBs matched immutable public Git blob IDs, SHA-256 and byte sizes before and after execution. Blender 4.3.2 CPU, 2 threads. The original over-cap R2 geometry is **never replaced**. This separate future-only pipeline derives a clearly named `<VEH-id>_R2_mobile_v1` node from its own existing authored R2.

All 35 audited targets are explicit civilian transport profiles: passenger/cargo rail and air, municipal/agricultural road equipment, fishing/freight/rescue/research/tourism watercraft. Their exact reviewed names and source IDs are pinned in the [cohort4 manifest](vehicle_r2_cohort4_manifest.json). All three source packs are static, flat independent meshes without skin, animation, morph targets or moving hierarchy. No weapon-specific geometry, paired motion assets or gameplay is designed or modified.

## Measured result

- **35/35 authored over-cap R2s** receive separate future mobile derivatives, 0 blocked, all **198–199 triangles**. Original audited roles **10,031 → 6,956** triangles for their future alternative (3,075 fewer, 30.65%). Original R2 tiers remain in each package unchanged.
- **147 existing R0/R1/R2 nodes** (49 original vehicle identities, all three original tiers), material/image/texture/accessor/mesh/transform records and logical binary prefixes are retained exactly, including the 35 authored over-cap R2 roles and every other original record.
- Each legacy pack has one original material with baked `COLOR_0` RGB, no texture or authored UV. The new mobile roles preserve that same material/channel coverage, finite original-bounded RGB and absence of UV; no skin or animation is added. Appended canonical RGBA data uses exact opaque alpha1.0. Actual Godot import initially detected one vertex with alpha0.9961 on VEH-000101 due to near-opaque float quantization. The final candidate corrects only newly appended alpha bytes to exact original opaque RGB semantics, never original bytes, RGB, transform or topology. A raw negative test rejects this precise near-opaque alpha defect.
- All existing scale-aware silhouette/center/ground guards pass. Largest R2-mobile ground-contact difference is **0.225317 m** (VEH-000198, within the existing proportional tolerance relative to its original large silhouette). The 35 roles remain future/reference-only, not certified live placement/physics.
- Final future derivatives total **5,193,212 bytes** vs **4,799,568** original bytes (+393,644 future-only bytes). None is staged into normal Android. The current V1 core manifest includes no vehicle from these three legacy transport packs.

| Future derivative (isolated, not live) | SHA-256 | Bytes |
|---|---|---:|
| Legacy_Air_Rail_001.glb | `24c78f3a610cd0e5727085d7538f15ad7ad6e8d90dd00e0e7a19cf67b72a856d` | 2,187,740 |
| Legacy_Road_Agri_002.glb | `e39ef835eb761dec6311055bfc42ce833549ef21dff9cc881a3ff70ede0eb3c4` | 1,846,088 |
| Legacy_Water_003.glb | `e17b2b497d24c8dba1673d60936e152cafc4196b0ef66650edfbb6f748407925` | 1,159,384 |

Exact original source pins:
- Air/rail: `5af52244ca6386b55c53a860759db306ffa083ec`, 2,027,868 bytes, SHA256 `eb4c1bdd841926d475d8b955d58455878f6c29767d4812c284d7969afa0effbe`.
- Road/agriculture: `ef87e89cf57ab8a9179d9a6c4cd73a9844b485d4`, 1,732,528 bytes, SHA256 `22f9a2d683b9f136c59b200f9492b08d303f9993a3cfcfdb62b59e8983cf1215`.
- Water: `990b52554fe1450d5ae9c83db4b81c24f3bb77c1`, 1,039,172 bytes, SHA256 `3cd5e1e222cdb39ded9242df45e9d066b8a5cfc99254dad12161b413ef370f2f`.

The [checked receipt](vehicle_r2_cohort4_receipt.json) includes per-role original/mobile triangle counts, exact named role binding and pivot, source/derived RGB range and material/UV-channel signatures, measured bounds, and original logical binary prefix proof. The future binaries are not duplicate-committed or archived: deterministic reproduction from exact original sources plus manifest/script/receipt is sufficient and preserves original source assets. An optional future archive must remain outside runtime and match exact output hashes.

## Reproduction and verification

```bash
blender -b --factory-startup --threads 2 --python-exit-code 2 \
  --python antigravity/tools/ag_a09_blender_generate_legacy_r2_mobile.py -- \
  --repo-root . --manifest antigravity/modules/AG-A09/vehicle_r2_cohort4_manifest.json \
  --out-dir /tmp/ag_a09_cohort4_out --check-expected
python3 antigravity/tools/ag_a09_verify_legacy_r2_mobile.py --repo-root . \
  --manifest antigravity/modules/AG-A09/vehicle_r2_cohort4_manifest.json \
  --cohort-root /tmp/ag_a09_cohort4_out --check-expected --negative-tests
```

Actual final markers:
- `AG_A09_COHORT4_VERIFIED packs=3 verified=35 blocked=0 preserved_original=147 live_promotions=0`
- `AG_A09_COHORT4_REPRODUCIBLE_BYTE_IDENTICAL=3 receipt=identical` (two independent corrected Blender runs).
- `AG_A09_COHORT4_INDEPENDENT_BINARY_QA packs=3 verified=35 blocked=0 preserved_original=147 failures=0`
- `AG_A09_COHORT4_NEGATIVE_QA checks=9 failures=0`: forged original blob/name, original role reused in place of versioned output, missing target, original substituted for future, altered original R2 binding, altered future-only metadata, missing baked vertex color and exact near-opaque alpha regression all rejected.
- `AG_A09_COHORT4_GODOT_IMPORT checks=1502 failures=0 unchanged_original_roles=147 mobile_roles=35`: actual Godot 4.8 gl_compatibility import, exact original vertex/index/normal/color arrays, transform/material/bounds, all 35 mobile counts, finite opaque colors, no fabricated UV and measured bottom alignment.

Godot scratch import:

```bash
repo=$(pwd)
cohort=/tmp/ag_a09_cohort4_out
qa=$(mktemp -d)
mkdir -p "$qa"/{source,future}
for f in Legacy_Air_Rail_001.glb Legacy_Road_Agri_002.glb Legacy_Water_003.glb; do
  cp "$repo/assets/runtime/transport/$f" "$qa/source/"
  cp "$cohort/$f" "$qa/future/"
done
cp "$cohort/vehicle_r2_generation_receipt.json" "$qa/vehicle_case.json"
cp "$repo/antigravity/tools/ag_a09_verify_legacy_mobile_import.gd" "$qa/"
printf 'config_version=5\n[application]\nconfig/name="AG-A09 legacy mobile scratch"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$qa/project.godot"
godot --headless --path "$qa" --editor --import
godot --headless --path "$qa" --script res://ag_a09_verify_legacy_mobile_import.gd
```

## Coverage boundary

The 90 missing original roles (cohorts 1–3) and 35 authored over-cap roles (cohort4) are now independently prepared for future low-poly use. Of the 125 role requirements, 20 already-approved R2s were reused and 105 new future-only tier alternatives were made. The 14 previously compliant authored R2s were not changed. This is not an assertion that all 139 vehicles are operational or that all variants are admitted to V1; live gameplay, roster/export/stage budget and physical Android device testing remain explicit separate gates. No cohort1–3 code, receipt or manifest changes are needed by this contract.
