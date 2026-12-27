# Nearby construction progress and condition clarity

No new construction authority, gameplay resources, stage geometry, material recipes, model IDs, packs, collisions, orientation or interior assets. The existing read-only render provider optionally copies labor_progress_bp for selected local planned/building rows from the existing authoritative progress() result; no stage receipt, private data, or new persistent state. Optional numeric values must be finite integers in range; legacy providers may omit. Local derived percentage is floored. All existing BLD frame and damage roles continue using their actual authored meshes. The 12 PBL active station definitions with no authored frame/damage roles retain exact checked R2/R1 proxies, now distinct material appearances for planned versus work underway, with vertex colors visible in the latter and damage proxy.

Labels: nearest eight visible work/damaged sites within 125 m, fixed-size billboard Label3D with dark outline and depth occlusion, no shadows. Work progress text updates only on changed snapshot value, not on wall-clock ticks. Reuse labels and existing meshes, no new geometry authoring, no extra per-building shadow passes, no labels for healthy finished or distant sites; no changes to model picking. Repair label explicitly shows condition, not repair-work progress.

## Executed verification
- Godot 4.8 actual imported meshes plus actual finite-resource construction owner: 32 checks passed, including actual shelter 6/18 person-hours and real PBL factory work, source vertex color/real mesh bounds, original authored BLD frame and completed/damaged paths, independent provider damaged-state fixture, eight-label cap, distance suppression and cleanup, unchanged construction and stock snapshots.
- Existing actual reference-world building-view boundary: 46 checks passed including older provider omitting optional metadata, out-of-range and fractional progress rejection.
- Existing actual 30-pack ticket regression: 81/81 checks passed.
- Existing full construction regression: 599 checks passed, zero failures, including 30 real staged GLBs, 451 exact roles, finite receipts, worker/time bounds, actual terrain and inventory.
- EGL/GLES3 llvmpipe neutral-lighting render of actual original PBL-000014 R1/R2 indexed triangles and vertex colors using the exact material colors: 59,460 changed pixels planned vs active work and complete vs damaged, five unique R2 vertex colors and eight R1 colors retained. Contact sheet inspected. This is approximate neutral raster evidence, not Godot display screenshots or actual Label3D screen-size proof. Godot headless verifies the real label properties and actual scene children, not physical Android pixel density or FPS.

Reproduce from world_generation/ after staging/importing existing packs:
    godot --headless --path . --script res://game/tests/verify_construction_clarity.gd
    godot --headless --path . --script res://game/tests/verify_building_view_boundary.gd
    godot --headless --path . --script res://game/tests/verify_building_ticket_regression.gd
    godot --headless --path . --script res://game/tests/verify_construction.gd
    CLARITY_QA_DIR=/tmp/construction_qa python game/tests/verify_construction_proxy_gles.py
GLES validation requires developer-only Python NumPy/Pillow and Mesa EGL; no Android production dependencies. Physical Android label readability, GPU costs and frame rates remain unverified.
