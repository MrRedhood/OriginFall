# AG-A07 — Citizen / Person Archetype LOD & Geometry Audit

- **Target LOD budgets:** `R0 <= 2200`, `R1 <= 650`, `R2 <= 150`
- **Scope:** Direct binary glTF 2.0 buffer parse (read-only; all originals preserved).

## V1 active (`world_generation/game/data/citizen_visual_registry_v1.json`)

- **Archetypes:** `26` (`0` unique GLB files)
- **Tier counts:** `{'R0': 26, 'R1': 26, 'R2': 26}`
- **Triangle ranges:** `{}`
- **Missing R2 count:** `0`
- **Over-budget entries:** `0`
- **Missing files:** `78` · **SHA mismatches:** `0` · **Tri mismatches:** `0`
- **Geometry issues:** `{}`
- **By stage:** `{'adolescent': 4, 'adult': 6, 'child': 4, 'elder': 4, 'infant': 4, 'young-child': 4}`
- **By sex:** `{'female': 14, 'male': 12}`
- **By species:** `{'SPC-000001': 26}`

## Full historical (`world_generation/game/data/citizen_visual_registry.json`)

- **Archetypes:** `138` (`73` unique GLB files)
- **Tier counts:** `{'R0': 138, 'R1': 138}`
- **Triangle ranges:** `{'R0': {'min': 4262, 'max': 9158}, 'R1': {'min': 476, 'max': 731}}`
- **Missing R2 count:** `138`
- **Over-budget entries:** `194`
- **Missing files:** `0` · **SHA mismatches:** `0` · **Tri mismatches:** `0`
- **Geometry issues:** `{'degenerate_triangles': 11256, 'invalid_skin_weights': 0, 'primitives_missing_skin': 40, 'primitives_missing_uv': 0}`
- **By stage:** `{'adolescent': 4, 'adult': 62, 'child': 60, 'elder': 4, 'infant': 4, 'young-child': 4}`
- **By sex:** `{'female': 70, 'male': 68}`
- **By species:** `{'SPC-000001': 26, 'SPC-000002': 8, 'SPC-000003': 8, 'SPC-000004': 8, 'SPC-000005': 8, 'SPC-000006': 8, 'SPC-000007': 8, 'SPC-000008': 8, 'SPC-000009': 8, 'SPC-000010': 8, 'SPC-000011': 8, 'SPC-000012': 8, 'SPC-000013': 8, 'SPC-000014': 8, 'SPC-000015': 8}`

