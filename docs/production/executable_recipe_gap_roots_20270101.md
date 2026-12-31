# Exact executable recipe input-gap triage — 2027-01-01

Audit-only acceptance evidence; no game runtime, stock, registration, playability, trade, asset or save definitions changed. Current game snapshot `feaa42159c7e071561993e8409c8c51c40f7faed`: **859 playable / 1,505 reference-only construction plans; 761 executable / 94 reference-only recipes**. Fresh Godot 4.8 compiler: **17,192 checks, zero failures**, exact compact ledger SHA256 `7b052a9f6f7680997a3d515b64a6ef12251b9cd557b905549b1154e9aafa95bf`. Full report SHA256 `f89ae4510d220bee28af31cfccef29059844796718e57e41629dc9c90444e2d7`. Separate read-only source-route dependency export: 2,583 resources, flora revision 15, SHA256 `7b155a0d4a58291a5363496ce677e80173a0179746e0e83f71d894da80f099ad`.

An independently computed fixed point matches every actual runtime compiler resource and recipe input witness, as well as every executable producer and direct source-kind set. This is an abstract source-chain check, not a guarantee of obtainable stock, sufficient quantities, reachable geography, staff, research, construction, finite import capacity, available time or physical Android performance.

## Results

- **634** exact resources have an abstract source-chain witness.
- **325** of the 761 executable recipes lack at least one exact witnessed input (**436** have complete abstract input witnesses).
- **230** distinct resource IDs appear as missing direct/transitive prerequisites of the 325 executable recipes.
- **210** distinct terminal missing roots have no exact current source or executable producer leading to a witnessed input. There are **zero** terminal unseeded dependency cycles.
- Every executable gap is traced to at least one terminal root; no new acquisition route was established by this audit. A resource/recipe flagged executable is not necessarily supply-complete.

| Exact missing terminal root | Direct dependent recipes | All affected recipes (including upstream) | Would close if solely this exact root gained a valid route |
|---|---:|---:|---:|
| `spring_water` | 47 | 47 | 35 |
| `eastern_honey_bee_honey` | 1 | 13 | 13 |
| `giant_honey_bee_honey` | 1 | 13 | 13 |
| `stingless_bee_melipona_honey` | 1 | 13 | 13 |
| `western_honey_bee_honey` | 1 | 13 | 13 |
| `atlantic_cod_meat` | 5 | 5 | 4 |
| `common_carp_meat` | 5 | 5 | 4 |
| `rainbow_trout_meat` | 5 | 5 | 4 |
| `atlantic_salmon_meat` | 4 | 4 | 4 |
| `halite` | 15 | 15 | 2 |

The hypothetical figures are not additive. The four bee honey roots independently enable one exact sorting recipe and the same twelve jam recipes through generic processed honey. Salt has many co-blocked inputs. A hypothetical witness simply closes the abstract graph, not actual gameplay.

## Why no recipes were promoted in this pass

The current live source owners index present finite actual source routes, wood/plant harvest, crops, carcasses, specialized hunts, managed livestock, and finite external merchant lots. Spring water is accepted as an exact household/water stock ID and used in fixtures, but there is no actual spring extraction route or executable spring-water producer. River/lake/rainwater or even separately treated potable water does **not** establish the exact `spring_water` input. The four distinct bee honey raw stocks lack an owner-backed collection mechanism; generic visual species or an extraction building definition cannot produce input honey. Exact fish meat, halite, spices, cultivated species and specific timber have similarly distinct catalog identities; visual or ecological registrations alone do not establish acquisition. A safe next step is to design verified source/harvest owners (or explicit separately authorized recipes using another suitable source), not alias unrelated stocks or alter historic recipes. No work here touches Astra's economy/trade scope or Antigravity's natural-source authorship.

## Reproduction

Run from the repository root after the actual staged Godot project is imported. Use absolute output paths outside the active Android runtime pack:

```sh
godot --headless --path world_generation --script game/tests/verify_city_playability.gd -- --write-report /tmp/full-runtime.json
godot --headless --path world_generation --script tools/export_recipe_gap_inputs.gd -- /tmp/source-dependencies.json
python world_generation/tools/audit_recipe_gap_roots.py --full-report /tmp/full-runtime.json --source-dependencies /tmp/source-dependencies.json --output /tmp/recipe-gap-roots.json
python world_generation/tools/audit_recipe_gap_roots.py --full-report /tmp/full-runtime.json --source-dependencies /tmp/source-dependencies.json --output /tmp/recipe-gap-roots.json --check-output
(cd world_generation/tools && python -m unittest -v test_audit_recipe_gap_roots.py)
```

Generated JSON contains every affected recipe ID, exact directly missing input IDs, station IDs, every terminal root group, independent closure metric and still-blocked co-prerequisites. Keep generated files development-only. The exporter never creates a settlement or claims ownership; the analyst refuses stale catalog or ledger hashes, mismatched source kinds, invalid exact producer edges, inconsistent runtime witnesses, duplicate dependency rows and changed output. Exact receipt and runtime evidence validated; source fingerprint records the runtime inputs, but a matching externally supplied evidence file alone does not prove fresh execution. Use the above fresh compiler and exporter in CI for that assurance.

Focused algorithm tests include OR alternatives, multi-input AND, shared downstream dependents, source cycles, 5,001-node iterative traversal, invalid source kinds/rows, invented producers, forged positive witnesses, a false seed under a legitimate source kind and deterministic, nonmutating analysis. Nine tests passed.
