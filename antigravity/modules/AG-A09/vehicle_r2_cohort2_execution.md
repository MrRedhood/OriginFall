# AG-A09 cohort 2 — exact Dot geometry execution

**Pinned source tree:** `332718b556f7c56aeeb6cd1c5b6eaca839514f01`. Blender 4.3.2 CPU, 2 threads, exact canonical append-only optimizer. Three static original civilian vehicle GLBs were obtained from their immutable public Git blob addresses and checked against the tree, exact SHA-256 and file size. No original, motion pack, cohort1 receipt, Android V1 overlay, core roster, gameplay owner or asset registry changed.

## Measured result

- **3 original packs / 30 previously missing source R2 roles verified.** Four already-approved V1 R2s (watercraft VEH-000032; road VEH-000059/061/063) reproduced exactly from canonical original sources and retained byte-for-byte in future outputs. The transition pack has no approved V1 derivative or selected core role; its unchanged original is the baseline, not a fictional approved derivative.
- **26 new future/reference-only R2 roles:** 9 exact healthy under-cap R1 primitive-reference copies and 17 canonical Blender simplifications. Future-role aggregate R1 **5,427 → 4,609** R2 triangles (818 fewer, 15.07%); all 30 roles including the 4 retained V1 roles total **6,387 → 5,349**. R2 range **76–199**, all within 200; zero invalid UVs, degenerate triangles or skin errors according to the existing exact verifier.
- All **150 original mesh nodes** (60 R0/R1, 90 used/damaged/maintenance), original material/image/texture/UV/accessor/node/transform records and logical binary prefixes remain unchanged; all four approved R2 records and their derivative logical binary prefixes remain unchanged. All three packs are static and contain neither skin nor animation; paired motion GLBs are intentionally untouched.
- Existing scale-aware silhouette/pivot checks pass every role. Maximum R2 ground-contact shift from R1 is **0.0759273 m** (VEH-000037, within the pre-existing scale-aware tolerance). This is not a new live placement/physics certification.
- Exact original hashes verified before/after output. Final future derivatives total **3,976,768 bytes**, compared with the mixed exact original/approved baseline **3,730,968 bytes** (+245,800 future-only bytes). None of these future packs is added to the normal Android runtime.

| Future derivative (isolated, not live) | SHA-256 | Bytes |
|---|---|---:|
| Vehicles_Civilian_Watercraft_004.glb | `bc47b53f84b3d9659f5d95425c82476f2c4def26dee52b62368db17f31f4fc29` | 1,310,048 |
| Vehicles_Civilian_Transition_005.glb | `df0d9dc82f0696d06ebec6c096ce469acdc86d2ff8ea691550760c83fca8de8c` | 1,131,552 |
| Vehicles_Civilian_Road_006.glb | `701d3b2c86d5f307f4c694e9e0eed105067aee120f6bbb0ce3a979b8bc72f776` | 1,535,168 |

Original source blobs:
- Watercraft: `d1a68285f8b69b7b30e77599807b596f59f2f565`, 1,218,808 bytes, SHA-256 `37ccc62340e57486850f06184a1b009c043c733ac8eb4474090438a465c88ba2`.
- Transition: `b9f7f4878af74b027b58f20b7bf03f921eecf125`, 1,063,452 bytes, SHA-256 `99bcdd909a3984b921a3ab0e86bfc8e71ab2cba879c4c80a6e11c15883ae073c`.
- Road: `ce5f2ae4770937535d164ad66c869409a2c90a09`, 1,395,420 bytes, SHA-256 `a35c18a72e5d341dbb6922805e64354bace568ebcf3db7c70855b56938bda9a3`.

The checked [cohort2 receipt](vehicle_r2_cohort2_receipt.json) contains per-role actual counts, material and UV signatures, bounds, pivot proof, original/approved logical binary-prefix proof and future output pins. The generated derivative binary files are not committed as duplicates or put in the archive. The exact original sources, manifest, generator, verifier and receipt are the durable non-duplicative representation. A future archive may be created only from precisely matching derivatives outside runtime export.

## Reproduce and verify

```bash
blender -b --factory-startup --threads 2 --python-exit-code 2 \
  --python antigravity/tools/ag_a09_blender_generate_vehicle_r2_cohort2.py -- \
  --repo-root . --manifest antigravity/modules/AG-A09/vehicle_r2_cohort2_manifest.json \
  --out-dir /tmp/ag_a09_cohort2_out --check-expected
```

The two existing approved V1 derivatives can be supplied with `--approved-geometry-root /path/to/v1-geometry`; otherwise the exact canonical generator reproduces them and verifies the existing pinned hashes. Independently verify:

```bash
python3 antigravity/tools/ag_a09_verify_vehicle_r2_cohort2.py --repo-root . \
  --manifest antigravity/modules/AG-A09/vehicle_r2_cohort2_manifest.json \
  --approved-geometry-root /path/to/v1-geometry \
  --cohort-root /tmp/ag_a09_cohort2_out --check-expected --negative-tests
```

Observed exact markers:

- `AG_A09_COHORT2_VERIFIED packs=3 approved_reused=4 future_generated=26 exact_copies=9 decimated=17 failures=0 live_promotions=0`
- `AG_A09_COHORT2_REPRODUCIBLE_BYTE_IDENTICAL=3 receipt=identical` (second canonical run from original alone, no supplied approved root).
- `AG_A09_COHORT2_INDEPENDENT_BINARY_QA packs=3 verified_roles=30 approved_reused=4 future_generated=26 failures=0`
- `AG_A09_COHORT2_NEGATIVE_QA checks=7 failures=0`: deliberately altered source blob/hash, duplicated ID, existing R2 claim, escaped path, missing approved geometry root and old baseline substituted for future output are rejected.
- `AG_A09_COHORT2_GODOT_IMPORT checks=1486 failures=0 unchanged_original_roles=150 reused_approved_roles=4 r2_roles=30`: actual Godot 4.8 gl_compatibility scratch import, equality of unchanged vertex/index/UV arrays, transforms and material assignments, valid nondegenerate far-role triangle surfaces and finite UVs.

For independent Godot import (Transition's comparison baseline is its original because no V1 derivative exists):

```bash
repo=$(pwd)
approved=/path/to/v1-geometry
cohort=/tmp/ag_a09_cohort2_out
qa=$(mktemp -d)
mkdir -p "$qa"/{source,approved,future}
for f in Vehicles_Civilian_Watercraft_004.glb Vehicles_Civilian_Transition_005.glb Vehicles_Civilian_Road_006.glb; do
  cp "$repo/assets/runtime/vehicles/$f" "$qa/source/"
  if test "$f" = Vehicles_Civilian_Transition_005.glb; then
    cp "$repo/assets/runtime/vehicles/$f" "$qa/approved/"
  else
    cp "$approved/assets/runtime/v1/vehicles/$f" "$qa/approved/"
  fi
  cp "$cohort/$f" "$qa/future/"
done
cp "$cohort/vehicle_r2_generation_receipt.json" "$qa/vehicle_case.json"
cp "$repo/antigravity/tools/ag_a09_verify_vehicle_import_cohort2.gd" "$qa/"
printf 'config_version=5\n[application]\nconfig/name="AG-A09 cohort2 scratch"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$qa/project.godot"
godot --headless --path "$qa" --editor --import
godot --headless --path "$qa" --script res://ag_a09_verify_vehicle_import_cohort2.gd
```

No new gameplay or live vehicle admission, frame-rate gain, physical Android performance or full rigid/moving vehicle simulation is claimed. Cohort1 remains unchanged. Future admission requires an explicit owner, roster, visual and stage-budget decision.
