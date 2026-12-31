# AG-A09 cohort 3 — exact Dot geometry execution

**Pinned source tree:** `332718b556f7c56aeeb6cd1c5b6eaca839514f01`. Blender 4.3.2 CPU, 2 threads, exact canonical append-only optimizer. Three original GLBs verified against the immutable Git tree blob IDs, precise SHA-256 and byte sizes, before and after generation. No original, motion pack, cohort1/2 manifest or receipt, Android V1 overlay, core roster, gameplay owner or asset registry changed.

## Measured result

- **3 source packs / 30 previously missing original R2 roles verified.** Five already-approved V1 R2s (freight VEH-000065; farm VEH-000075/078/081; field/rail VEH-000091) reproduced exactly and reused byte-for-byte in the future derivatives.
- **25 new future/reference-only roles:** 5 exact healthy under-cap R1 primitive-reference copies and 20 canonical Blender reductions. Future-role aggregate R1 **5,898 → 4,755** R2 triangles (1,143 fewer, 19.38%); all 30 roles including 5 approved total **7,001 → 5,628**. New R2 range **86–199**, within 200; all existing 5 approved roles also within cap. No invalid UVs, degenerate triangles or skin errors in exact verification.
- **150 original mesh nodes** (60 R0/R1 and 90 used/damaged/maintenance), material/image/texture/UV/accessor/node/transform records and logical binary prefixes are unchanged. Five original approved R2 records and the entire approved logical binary prefix preserved. All three packs are static without skin or animation; paired motion GLBs are intentionally untouched.
- All existing scale-aware silhouette and pivot checks pass. Maximum R2 ground-contact difference from R1 is **0.147252 m** (VEH-000067, within previous scale-aware tolerance). This is not a live placement certification; the role remains future-only.
- Final future derivatives total **4,121,068 bytes** vs **3,841,556** approved baseline bytes (+279,512 future-only bytes). Not staged into normal Android runtime.

| Future derivative (isolated, not live) | SHA-256 | Bytes |
|---|---|---:|
| Vehicles_Civilian_Freight_007.glb | `5c7149cd1804859c46d061f4d74629db90e636a70d552096c856ace101fab5c5` | 1,393,900 |
| Vehicles_Civilian_Farm_008.glb | `943b3ea59b6b95f46c152752dc24fcd7c54db496893697530c93982869a3c7a0` | 1,372,624 |
| Vehicles_Civilian_Field_Rail_009.glb | `4f91682b1674ff98f7acf59a398782458d88176c924d65fb00244f147ff383fa` | 1,354,544 |

Original sources:
- Freight: `ad44efbcf33b5301b72cbfdf54f7110010731008`, 1,267,920 bytes, SHA-256 `cc39ba9b762a9e09447e4349f576925f96406e8244c0cc71e357389a07cb6f6e`.
- Farm: `21d95e03117852ee294c7d997a6779bb8d1733e1`, 1,270,440 bytes, SHA-256 `a4006cc32004d21fb54ad1f429ff0346c34a35d1562a7caa649c1a38ca43326a`.
- Field/rail: `2ff994c791054966f67dd0803e687b8e367f18d6`, 1,244,460 bytes, SHA-256 `e22ab82b877c4c4b62ba28cb92b4bdce90b10d549c2e86c5323f16e7d17b08f1`.

The [checked cohort3 receipt](vehicle_r2_cohort3_receipt.json) records exact per-role geometry bounds, material/UV signatures, pivot and original/approved binary-prefix proofs and derivative pins. Generated binaries are not committed or archived as duplicates; reproducibility from immutable source plus checked recipe/receipt is the durable nonduplicative representation.

## Reproduction and verification

The cohort2 tools are narrowly generalized to explicit `--cohort 3` with distinct immutable source pins and expected role split. Default cohort2 behavior remains unchanged; its original manifest and receipt remain byte-identical.

```bash
blender -b --factory-startup --threads 2 --python-exit-code 2 \
  --python antigravity/tools/ag_a09_blender_generate_vehicle_r2_cohort2.py -- \
  --cohort 3 --repo-root . \
  --manifest antigravity/modules/AG-A09/vehicle_r2_cohort3_manifest.json \
  --out-dir /tmp/ag_a09_cohort3_out --check-expected
python3 antigravity/tools/ag_a09_verify_vehicle_r2_cohort2.py --cohort 3 --repo-root . \
  --manifest antigravity/modules/AG-A09/vehicle_r2_cohort3_manifest.json \
  --approved-geometry-root /path/to/v1-geometry \
  --cohort-root /tmp/ag_a09_cohort3_out --check-expected --negative-tests
```

Add `--approved-geometry-root /path/to/v1-geometry` to Blender if exact existing V1 derivatives are available. Without it, canonical reconstruction verifies the existing three V1 derivative hashes before adding the 25 future R2 roles.

Actual markers:
- `AG_A09_COHORT3_VERIFIED packs=3 approved_reused=5 future_generated=25 exact_copies=5 decimated=20 failures=0 live_promotions=0`.
- `AG_A09_COHORT3_REPRODUCIBLE_BYTE_IDENTICAL=3 receipt=identical`, independent second canonical build from originals without the supplied approved root.
- `AG_A09_COHORT3_INDEPENDENT_BINARY_QA packs=3 verified_roles=30 approved_reused=5 future_generated=25 failures=0`.
- `AG_A09_COHORT3_NEGATIVE_QA checks=7 failures=0`, altered original blob/hash, duplicate ID, existing-tier claim, escaped path, missing approved geometry, old baseline substituted for future.
- `AG_A09_COHORT3_GODOT_IMPORT checks=1492 failures=0 unchanged_original_roles=150 reused_approved_roles=5 r2_roles=30`, actual Godot 4.8 gl_compatibility import.
- Generalized default cohort2 rerun: its 3 output GLBs and receipt remained byte-identical, independent binary check 30/30, negative 7/7, actual Godot **1,486/1,486** exactly as prior acceptance.

Godot reproduction uses the cohort2 scratch command in the prior execution document, with these exact three filenames, approved derivatives for all three, the cohort3 generated receipt as `vehicle_case.json`, and the same generalized `ag_a09_verify_vehicle_import_cohort2.gd`.

## Scope boundary

Cohorts 1–3 cover **90 missing original static vehicle R2 roles across 9 original packs**. They reuse **20 existing approved V1 R2s** and provide **70 new future-only derivatives**. No live roster, vehicle gameplay, additional assets or Android runtime bytes changed. The separate **35 historical existing over-cap R2** roles are not part of this missing-tier work. Motion/rigged companions and actual physical Android performance remain outside this proof.
