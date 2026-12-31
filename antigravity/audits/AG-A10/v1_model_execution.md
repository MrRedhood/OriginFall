# AG-A10 — verified active V1 model-level alignment (Dot execution)

The historical source audit is a **mesh-local diagnostic**, not a count of buildings with bad pivots. Its 12,003 meshes include different LODs and construction/damage/maintenance roles throughout the source library. Its 3,402 below-ground and 316 raised observations do not establish placement defects; neither should the 2,626 off-center observations be corrected blindly. Authored foundation geometry and intentionally raised parts must remain intact.

## Exact active roster check

At source `feaa421`, the V1 plan and manifest select 151 physical building models across 41 source packs (two other gameplay records are procedural and have no GLB). The existing V1 normalization pipeline was reproduced non-destructively from exact source SHA-256s; all 37 produced building derivative pack SHA-256s and sizes match the approved geometry overlay. Four packs use original bytes. The independent model audit uses actual binary POSITION arrays, not accessor header bounds, checks the selected R0 named role plus descendants and glTF default-scene node hierarchy/TRS, and separately measures mesh-local bounds because `building_presenter.gd::_collect` extracts the Mesh resource rather than keeping imported scene transforms.

| Observation | Count |
|---|---:|
| Physical V1 R0 models | 151 |
| Original source base below −1 mm | 61 |
| Original source base above +1 mm | 12 |
| Existing normalization correction verified (ground or X/Z center) | 118 |
| Already aligned within tolerance | 30 |
| Documented authored below-grade foundation retained | 3 |
| Active R0 ground/center, transform or footprint review required | 0 |
| Active R0 named meshes with local/scene bounds identical | 151 |
| Actual source GLB hashes rechecked unchanged after reproduction | 41 |

Every ordinary active R0 base and every active R0 horizontal footprint center rounds to 0 at 9 decimal places. No R0 extent exceeds its declared tile footprint width/depth. The exact retained foundations are `BLD-000010` wetland piles (−0.200000003 m), `BLD-000017` stilt piles (−0.180000007 m), and `BLD-000032` rainwater basin (−0.360000014 m); each is matched to its authored source literal and existing manifest. These are not defects and must never be snapped to ground. No new derivative is needed for this roster. This is geometry evidence, not a promise about terrain slope, animation, game logic, or visual placement on every terrain type.

The selected **geometry-stage** building packs contain 76 embedded images with recognized PNG/JPEG dimensions: 39 at 512², 37 at 1024², zero unknown sizes, zero above 1024 and zero non-power-of-two. They are pack-level counts (including any shared/unselected art in the packs), not per-building texture allocations. They are measured before separate export texture derivatives/ETC2 import; this does not establish compression, final APK size, or GPU memory use.

All 151 exact source/active R0 details, scene bounds, authored depth, packed texture dimensions, and immutable source/approved SHA-256 receipts are recorded in [v1_model_audit.json](v1_model_audit.json). The audit does not certify reference-only/nonselected buildings; those require a similarly scoped model/role/placement/authoring review before promotion.

## Reproduce

With the canonical complete source checkout and pinned Blender 4.3.2, first run the established generator:

```sh
python world_generation/tools/generate_v1_geometry.py --repo-root . --output /tmp/originfall-v1-geometry --blender blender
python antigravity/tools/ag_a10_v1_model_audit.py --repo-root . --geometry-root /tmp/originfall-v1-geometry --out /tmp/ag-a10-model-audit.json
python -m unittest discover -s antigravity/tests -p 'test_ag_a10*.py' -v
```

The execution here reproduced the exact building subset directly with `normalize_v1_building_pivots.py` and the 41 approved building plan entries, then checked output via the existing overlay mapping. Its marker was `V1_PIVOT_RESULT packs=41 models=151 ground_drift=73 center_drift=107 intentional=3 failures=0`. The full generator above reproduces the same 37 building packs plus unrelated fauna/vehicle packs. The model audit refuses missing/mismatched approved geometry, unknown texture dimensions, and any active model review; wrong-root negative exited nonzero and created no false receipt. The normalizer, overlay, runtime staging rules, assets and gameplay have **not** been altered by this audit.
