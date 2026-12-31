# AG-A09 cohort 1 — Dot execution and verification

**Source revision:** `d66b3dcb4ded1d8d5ee44b6ddf303ba742b58bb8`. Exact pinned Blender 4.3.2 ran on Dot's cloud. The immutable original AG manifest described 30 missing source R2 tiers, but the approved V1 overlay already contains 11 exact derivatives for these same packs. The original manifest remains an input, not a claim about the live runtime.

## Measured result

- **3 source packs / 30 R2 roles verified.** The 11 existing approved V1 roles were independently reproduced byte-for-byte against their already-pinned hashes and reused, not regenerated as new game assets.
- **19 new future/reference R2 roles:** 5 exact copies of healthy already-under-cap R1 primitive references and 14 canonical Blender decimations. Combined future R1 triangle total **4,408 → 3,627 R2 triangles** (781 fewer, 17.72%). New R2 range **132–199**; all within the 200-triangle ceiling.
- All **150 original mesh nodes** (including 60 R0/R1 and 90 used/damaged/maintenance nodes), original material/image/UV/accessor records and logical binary prefixes remain unchanged. The additional 11 approved R2 mesh records/nodes and full derivative binary prefix also remain unchanged in the future packs.
- All 30 R2 transform/pivot bindings and source material/UV-channel signatures verified; maximum R2 ground-contact drift from R1 **0.003535 m**. All three source packs are intentionally static: no skin or animation clips exist, and none were introduced.
- Exact original source SHA-256 values checked before and after execution; all 3 unchanged. No original GLB, asset registry, V1 plan, overlay, existing carrier presenter or archive was edited.
- The 2 actual haul roles (drag sledge and hand barrow) already have V1 R2 geometry at 164 and 92 triangles respectively, equivalent to their existing R1 triangle counts. Their ordinary runtime still uses its established R1 presentation; no new live role, vehicle gameplay or widened Android roster is claimed.
- The final future cohort derivatives total **4,251,676 bytes** versus 4,067,948 already-approved V1 derivative bytes (183,728 additional bytes, future package only). No extra GLB is staged into normal Android V1.

| Future derivative (isolated pack, not live runtime) | SHA-256 | Bytes |
|---|---|---:|
| Vehicles_HumanPowered_001.glb | `213cf9f667b195dfea009a9c56773f41c3d55003a127f8042cf052113cbbd4c9` | 1,278,352 |
| Vehicles_Cycles_AnimalDrawn_002.glb | `228e52240b5394688d83ac485724173209b34914a90731e205983128e4b89108` | 1,562,404 |
| Vehicles_Wagons_Rivercraft_003.glb | `44f5403883aab8f11c74036898e9401ffd1ed972efa651a35bed419f78fbb8c2` | 1,410,920 |

Complete per-role bounds, exact geometry counts, material/UV signatures, original and approved byte-prefix proofs, and output pins are in [vehicle_r2_cohort1_receipt.json](vehicle_r2_cohort1_receipt.json). The future GLBs are already generated and verified, but are not committed as duplicate binary packs, are not stored in the repository archive, and are not part of normal Android staging. The original input manifest, checked deterministic receipt, exact source packs and generator are the durable non-duplicative representation. Optional future archival copies must match the three exact hashes above and remain outside runtime export; no archive copy is required for reproduction.

## Reproduction

Use the existing pinned Blender 4.3.2 canonical append-only optimizer, not the original whole-scene import/re-export process that could alter unchanged geometry and material records.

```bash
blender -b --factory-startup --threads 2 --python-exit-code 2 \
  --python antigravity/tools/ag_a09_blender_generate_vehicle_r2.py -- \
  --repo-root . --manifest antigravity/modules/AG-A09/vehicle_r2_cohort1_manifest.json \
  --out-dir /tmp/ag_a09_cohort1_out --check-expected
```

If an exact existing V1 geometry root is available, add `--approved-geometry-root /path/to/v1-geometry` to avoid repeating its approved baseline build. Verify separately with:

```bash
python3 antigravity/tools/ag_a09_verify_vehicle_r2.py --repo-root . \
  --manifest antigravity/modules/AG-A09/vehicle_r2_cohort1_manifest.json \
  --approved-geometry-root /path/to/v1-geometry \
  --cohort-root /tmp/ag_a09_cohort1_out --check-expected
```

## Additional verification

- Repeated the generation **from canonical source alone** (no supplied approved root), using `--check-expected`: all three future GLBs and the complete checked receipt reproduced byte-for-byte. The approved baseline generation again matched its existing pins.
- All **13/13** AG-A09 Python unit tests passed: original manifest/audit tests plus exact cohort split, byte-prefix/source state preservation, pivot/UV/material defects, over-cap far roles, invalid source pins/targets, missing/corrupt approved path and path-escape rejection.
- Actual Godot 4.8 `gl_compatibility` scratch import of source, approved and future packs: **1,528/1,528 checks**, 150 unchanged imported original roles (exact arrays/transform/material assignment), 11 unchanged approved R2 roles and all 30 actual R2 nodes within cap with finite UVs and no degenerate triangle. No runtime audience or performance claim.
- Actual adversarial commands rejected an invalid approved root (rc 2; no output published), a future pack replaced by the old approved pack (rc 1), and a conflicting existing output (rc 2; existing bytes and directory contents unchanged).

To reproduce the isolated Godot import test after generating the future cohort and obtaining the three exact approved derivatives from the existing V1 geometry root:

```bash
repo=$(pwd)
approved=/path/to/v1-geometry
cohort=/tmp/ag_a09_cohort1_out
qa=$(mktemp -d)
mkdir -p "$qa"/{source,approved,future}
for f in Vehicles_HumanPowered_001.glb Vehicles_Cycles_AnimalDrawn_002.glb Vehicles_Wagons_Rivercraft_003.glb; do
  cp "$repo/assets/runtime/vehicles/$f" "$qa/source/"
  cp "$approved/assets/runtime/v1/vehicles/$f" "$qa/approved/"
  cp "$cohort/$f" "$qa/future/"
done
cp "$cohort/vehicle_r2_generation_receipt.json" "$qa/vehicle_case.json"
cp "$repo/antigravity/tools/ag_a09_verify_vehicle_import.gd" "$qa/"
printf 'config_version=5
[application]
config/name="AG-A09 scratch QA"
[rendering]
renderer/rendering_method="gl_compatibility"
' > "$qa/project.godot"
godot --headless --path "$qa" --editor --import
godot --headless --path "$qa" --script res://ag_a09_verify_vehicle_import.gd
```

**Observed markers:** `AG_A09_COHORT_VERIFIED packs=3 approved_reused=11 future_generated=19 exact_copies=5 decimated=14 failures=0 live_promotions=0`; `AG_A09_INDEPENDENT_BINARY_QA packs=3 verified_roles=30 approved_reused=11 future_generated=19 failures=0`; `AG_A09_GODOT_IMPORT checks=1528 failures=0 unchanged_original_roles=150 reused_approved_roles=11 r2_roles=30`; `AG_A09_REPRODUCIBLE_BYTE_IDENTICAL=3`. Future runtime admission requires a later explicit gameplay, roster, stage-budget and actual-device validation decision.
