# Original building artwork restoration

This render-only restoration preserves building identities, actual source pack
mesh geometry, original material/texture bindings, existing gameplay ownership,
research gates, construction costs, site/plot footprints, and save schema.
Fixed candidates use original R0 within the existing near distance (100 m),
R1 at medium distance, and original R2 at far distance. Authored frame/damaged
meshes are selected when present; otherwise the existing construction/damage
visual treatment uses original R1. No generic exterior substitute is used for
admitted identities.

## Exact staged-source audit

- 46 existing staged building GLBs contained 558 authored R0 identities.
- 95 were the original base manifest. Of the other 463: 54 already used
  authored visual bindings, 171 had reference-only gameplay owners, 7 were
  dynamic owner roles, and 231 playable fixed procedural-render candidates had
  matching original R0/R1/R2 source nodes.
- 96 candidates failed conservative footprint or ground bounds; another 35
  had source/owner dimensions differing over 25%. Neither group was admitted.
- The resulting 100 geometric matches included three actual livestock pen
  aliases (turkey range, pigeon loft, peafowl aviary), retained as dynamic pens.
- 97 exact playable fixed source identities passed; 437 measured original
  R0/R1/R2/frame/damaged roles in 29 already-staged source packs.
- First cohort: 46 identities in 17 already-approved base packs. Second:
  51 identities (36 in already-approved variant/early/river/civic packs
  and 15 in four already-staged original packs with independently certified
  visual-only Git blob proofs). No new pack payload, reference gameplay promotion or file
  deletion.

Proof in game/data/authored_building_overlays.json identifies actual owner role
and measured footprint, original source pack SHA-256/bytes/Git blob, role
triangle and surface counts, and geometry extents. Near roles are limited to
2,200 triangles; all admitted roles fit the existing footprint without
scaling. Exact source geometry/material resources are checked again at import.
Invalid/absent optional role evidence fails closed per visual identity, not
for other approved models in the same pack. The original three-pack lazy cache
and MultiMesh batching are preserved.

## Reproduce

From repository root:

    python world_generation/tools/verify_authored_building_overlays.py --project world_generation --repository-root .

Use --project "$STAGE" --staged for texture-optimized Android staging files.
The source invocation verifies exact SHA-256 and committed Git blob.
Godot runtime QA is res://game/tests/verify_authored_building_overlays.gd.
It imports exact roles, checks actual playable owner data, opens all original
near previews, completes a finite-material fixture workplace and verifies
built/preview use the identical R0 mesh resource, and rejects a wrong generic
mesh. Visual operations conserve owner state and inventory. This is not a
physical-phone performance claim.
