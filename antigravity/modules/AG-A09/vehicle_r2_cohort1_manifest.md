# AG-A09 — Vehicle R2 Derivative Pipeline (Cohort 1)

- **Original planning status (immutable manifest input):** `unrun_Dot_cloud_required`
- **Actual execution evidence:** See [verified cohort receipt](vehicle_r2_cohort1_receipt.json) and [execution report](vehicle_r2_cohort1_execution.md) when available. This manifest is an input proposal, not a live-runtime admission record.
- **Target budget:** `R2 <= 200` triangles per vehicle
- **Packs:** `3` · **Target vehicles:** `30`
- **Generator script:** `antigravity/tools/ag_a09_blender_generate_vehicle_r2.py`

## Reproducible Command for Dot (Cloud Blender)

```bash
blender --background --python antigravity/tools/ag_a09_blender_generate_vehicle_r2.py -- --manifest antigravity/modules/AG-A09/vehicle_r2_cohort1_manifest.json --repo-root . --out-dir $TMPDIR/ag_a09_cohort1_out
```

## Packs & SHA-256 Pins

| Source Pack | Bytes | SHA-256 | Targets |
|---|---:|---|---:|
| `assets/runtime/vehicles/Vehicles_HumanPowered_001.glb` | 1,202,600 | `28e5f1ccd03ca04fa2a89cadfd15563653539c194a7ae479695ddc09f14f725a` | 10 |
| `assets/runtime/vehicles/Vehicles_Cycles_AnimalDrawn_002.glb` | 1,438,952 | `9e3a4729ab7e7553146dac6f44aa451f0f776bdf2aff46c104cca5e92a6a2454` | 10 |
| `assets/runtime/vehicles/Vehicles_Wagons_Rivercraft_003.glb` | 1,308,020 | `dfca82b339616cd3927fbde53b0aed68a826eb78f1ad2e78c0049babadc16e10` | 10 |
