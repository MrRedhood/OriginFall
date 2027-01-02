# Source-authored shelter surfaces inside real livestock plots

This visual-only change does not change paid construction definitions, placement validation, orientation, animal admission, breeding, care, resource receipts, saved state, animal movement or terrain. It does not add a new placement/feeding authority. Existing 6 adjustable livestock plot plans and 29 fixed managed pen plans remain unchanged.

Two exact standalone shelter forms are used, not imported fixed enclosing fences:

- Pigeon loft, fixed 6 × 6 m managed pen: actual 4.05 × 3.85 × 3.945 m source art; R0/R1/R2 188/128/80 triangles.
- Mobile poultry coop, adjustable 10–200 m plot: actual 4.25 × 3.25 × 2.168 m source art; R0/R1/R2 744/248/236 triangles.

All are original identity-transform nodes from the already staged 1,667,264-byte Priority Husbandry 005 GLB. Both fit strictly inside the actual minimum footprint and retain the full terrain-following fence. Each source's entire original surface is appended at its existing local origin, with the same positions, UVs, indices and material; Godot surface serialization may re-quantize decoded normal/tangent directions (<0.0005 tested). No source scaling, changed materials, fake animals or added per-plot scene nodes. Near/intermediate/distant source LODs use existing 100m/350m thresholds and the existing bounded three-pack loader. Unavailable/unverified sources retain the actual fenced perimeter and explicitly unresolved visual, never a falsely claimed original shelter. Other enclosures retain their existing rendering.

## Verification

- Original committed Git blob, SHA-256, actual binary POSITION data, exact root nodes, actual profile provenance and measured role geometry: `python world_generation/tools/verify_authored_livestock_shelters.py --project world_generation --repository-root .`.
- Previously imported exact staged asset geometry: same verifier with `--project "$STAGE" --staged`. Both printed `AUTHORED_LIVESTOCK_SOURCE_QA identities=2 roles=6 staged=False/True failures=0`.
- Actual staged headless Godot 4.8 fixture: `godot --headless --path "$STAGE" --script res://game/tests/verify_authored_livestock_shelters.gd` printed `AUTHORED_LIVESTOCK_SHELTER_QA checks=78 failures=0 identities=2`, exit 0. It exercised real elapsed paid 6 × 6m pigeon and 14 × 12m poultry construction, ordered research, actual source-receipt animal admission from the seeded world (labelled finite fixture inputs, not a player acquisition demonstration), source surface/material and real R0/R1/R2 rendering, the 200 × 200m limit, exact original slope fence arrays, rejected asset roles, existing cache limit and snapshot equality for actual animals, paid construction and owned stock before/after render operations. No physical Android FPS or GPU-memory claim. Existing original source and archive files untouched.
