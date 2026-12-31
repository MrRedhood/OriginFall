# AG-A07 — Citizen / Person Archetype LOD & Geometry Audit

- **Source revision:** `5fa6893f23b2dbfdd90e6fc9ce5451715c6c16d2`
- **Target caps:** `R0 <= 2200`, `R1 <= 650`, `R2 <= 150`
- **V1 gate:** **PASS** · Geometry root: `separate_generated_root`
- **Evidence:** Registered ≠ measured ≠ independently verified; an unknown count is not a pass.
- **Budget:** Sum of actual mesh node instances, including repeated meshes; unique geometry shown separately.
- **Rig scope:** Rigid role primitives/accessories are not missing skin on a skinned node.
- **Preservation:** No source GLB, archive, registry or model is modified.

## V1 active generated roster

- **Archetypes:** `26`; parsed packs: `26`; actual container bytes: `9727384`
- **Registered / measured / verified tiers:** `78 / 78 / 78`
- **Unverified (unknown budget):** `0`; unmeasured: `0`; missing files: `0`
- **Verified by tier:** `{'R0': 26, 'R1': 26, 'R2': 26}`
- **Measured triangle ranges and totals:** `{'R0': {'min': 2099, 'max': 2100, 'total': 54589}, 'R1': {'min': 476, 'max': 500, 'total': 12904}, 'R2': {'min': 139, 'max': 140, 'total': 3638}}`
- **Measured over cap:** `0`; missing R2 metadata: `0`
- **Integrity mismatches:** SHA `0`, bytes `0`, triangles `0`
- **Mesh references / unique mesh objects / repeats:** `78 / 78 / 0`
- **Render-instance geometry issues:** `{'degenerate_triangles': 0, 'primitives_missing_uv': 0, 'invalid_uv_accessors': 0, 'primitives_missing_skin': 0, 'invalid_skin_weights': 0, 'rigid_skin_attribute_primitives': 0, 'unsupported_skin_set_primitives': 0}`
- **Unique mesh/skin-binding issues:** `{'degenerate_triangles': 0, 'primitives_missing_uv': 0, 'invalid_uv_accessors': 0, 'primitives_missing_skin': 0, 'invalid_skin_weights': 0, 'rigid_skin_attribute_primitives': 0, 'unsupported_skin_set_primitives': 0}`
- **Informational small-area triangles (old AG cutoff; not invalid):** `0` instances / `0` unique.
- **Rig classification:** `{'rigid_only_role_primitives': 0, 'rigid_accessory_primitives': 0, 'skinned_primitives': 502}`
- Checked generated registry match: `True`; approved roster match: `True`.

## Full historical source

- **Archetypes:** `138`; parsed packs: `73`; actual container bytes: `73903048`
- **Registered / measured / verified tiers:** `276 / 276 / 276`
- **Unverified (unknown budget):** `0`; unmeasured: `0`; missing files: `0`
- **Verified by tier:** `{'R0': 138, 'R1': 138, 'R2': 0}`
- **Measured triangle ranges and totals:** `{'R0': {'min': 4262, 'max': 9158, 'total': 1140324}, 'R1': {'min': 476, 'max': 731, 'total': 82448}}`
- **Measured over cap:** `194`; missing R2 metadata: `138`
- **Integrity mismatches:** SHA `0`, bytes `0`, triangles `0`
- **Mesh references / unique mesh objects / repeats:** `276 / 276 / 0`
- **Render-instance geometry issues:** `{'degenerate_triangles': 0, 'primitives_missing_uv': 0, 'invalid_uv_accessors': 0, 'primitives_missing_skin': 0, 'invalid_skin_weights': 0, 'rigid_skin_attribute_primitives': 0, 'unsupported_skin_set_primitives': 0}`
- **Unique mesh/skin-binding issues:** `{'degenerate_triangles': 0, 'primitives_missing_uv': 0, 'invalid_uv_accessors': 0, 'primitives_missing_skin': 0, 'invalid_skin_weights': 0, 'rigid_skin_attribute_primitives': 0, 'unsupported_skin_set_primitives': 0}`
- **Informational small-area triangles (old AG cutoff; not invalid):** `11256` instances / `11256` unique.
- **Rig classification:** `{'rigid_only_role_primitives': 40, 'rigid_accessory_primitives': 0, 'skinned_primitives': 1456}`
- Historical source findings are warnings; non-V1 source archetypes remain unoptimized/reference evidence.
- Original source of active V1 roster: `26` archetypes, `52` verified source tiers, `26` measured over cap, `26` missing R2 metadata; not a generated geometry claim.
- Source not admitted to V1: `112` archetypes, `224` verified source tiers, `168` measured over cap, `112` missing R2 metadata; not a generated geometry claim.
