# Building rendering boundary (version 1)

OriginFall now keeps the construction renderer independent of construction
ownership. This is an actual exercised Godot adapter, not OriginAI integration.
OriginAI remains a separate project and no native engine, ABI, or authoritative
NPC state is duplicated by this work.

## Two read-only calls

A provider is a Godot RefCounted object with `visual_catalog()` and
`render_snapshot(latitude, longitude, max_distance_m, limit)`. Both return
fresh Dictionaries using API version 1 and exact signed world-seed **strings**.
The renderer does not hold construction, production, ecology, or world state.
The local provider holds weak references to the existing local owners, and
fails when either expires.

- Catalog: `{"ok":true,"version":1,"world_seed":"…","definitions":[…]}`, with
  `id`, `pack_file`, five named `mesh_roles` (complete, near, far,
  construction, damaged), and `state_mesh_proxy` in each visual definition.
  The local adapter strips construction recipes, material requirements, tech
  trees, and history. Presenter binding validates every pack+mesh against
  the existing shipped checked building asset manifest (30 packs, 95
  definitions at this checkpoint). IDs and roles remain stable.
- Snapshot: `{"ok":true,"version":1,"world_seed":"…","rows":[…]}` with only
  stable `id`, `definition_id`, `status`, integer `condition` (0–10000),
  `distance_m`, optional integer labor_progress_bp (0–10000) for planned/building rows, integer cardinal `orientation_deg` (0, 90, 180, 270), and an XYZ array of render-local metre coordinates. Older conforming version-1 providers may omit orientation (authored default 0°); invalid explicit values fail closed. Rotation is clockwise from authored default, not a change in geographic position or editable authoritative state. It is a
  bounded nearest-48 view, maximum query radius 2,000 m, deterministic
  distance/ID ordering. Local coordinates are relative to the current
  render anchor, not authoritative movement. Cancelled sites are omitted.
  Construction labor progress is derived from the existing local owner for selected nearby rows only. Older providers may omit it; malformed values fail closed. It does not represent repair progress or authorize occupancy. The local owner returns at most 1,024 scalar rows and no nested state;
  this is bounded local preview work, not a planetary spatial index.
- The presenter rejects invalid/mismatched snapshots before rendering or
  retaining a foreign record (duplicate IDs, unknown visuals, unsafe names,
  non-finite values, out-of-scope distance, too many rows). No arbitrary paths
  can be loaded by the provider. The existing one-ticket loader, cache limit,
  individual mesh extraction, and visible-node lifecycle are preserved.
- `inspection_candidates()` exposes only stable instance/visual IDs, kind,
  AABB and transform **value types** from currently rendered geometry, no
  Nodes or mutable owner objects. World picking uses this same visible
  projection; rich profile/workshop actions retain their separate owner and
  validation rules.

## Future native integration and visual design

Keep the authoritative simulation and command validation in its owner.
A future Godot-side OriginAI adapter need only supply a version-1 read-only
provider and call `bind_source(provider)`; it should map canonical visual
IDs to the already shipped catalog in Godot, query the authoritative native
spatial subset and project positions into the current render anchor. Do not
create parallel world state or native copies of artwork. `bind(world, authority)`
still creates the local provider for the independent workshop preview.
Unrelated commands continue through the existing trusted Session/engine
boundary; no provider method may create, edit, consume, construct, or
advance anything. This does not claim a native ABI has been wired or tested.

Visual designers can change render-local LOD distances, proxy materials,
mesh roles/checked visual manifests and presentation styling independently
of resource, inventory, calendar, and task execution. Do not change stable
definition identity, nor reinterpret a visual as a verified operational
building. Keep the current one-owned-ticket loading contract and bounded
mobile renderer.

## Verification

Actual Godot 4.8.0 headless reference atlas and existing imported GLBs:

- `game/tests/verify_building_view_boundary.gd`: 42 checks, zero failures.
  Actual terrain placement, actual displayed mesh and inspection identity,
  alternate provider with no construction methods, exact signed seed,
  rebasing, value-copy isolation, stale/foreign/forged provider rejection,
  no authority or inventory change, expired-owner rejection.
- Existing `verify_building_ticket_regression.gd`: 81/81, actual 30 packs,
  eight repeated discard/rebind cycles, active ticket consumed.
- Existing `verify_construction.gd`: 599/599, including real terrain,
  actual 451 mesh roles, finite ledger, calendar and construction chain.

The final suite was rerun on the exact current utility-rebased construction
source with only the additive projection method. Device-native Android
performance and native OriginAI integration remain unverified.

## Nearby work-state presentation
At most eight nearest visible non-finished, repairing or severely damaged sites within 125 m of the current view target display fixed-size depth-occluded billboard labels above their actual mesh bounds. Active building labels show the optional factual labor percentage (floored to avoid claiming completion early); older providers display only “Building”. Repair and damage labels show actual condition percentage, not a fabricated repair-completion estimate. Completed healthy sites and distant sites keep no label. Labels are reused, updated only with snapshot changes, have no shadows or picking semantics, and unload with the mesh. Existing actual authored BLD frame/damage roles remain unchanged; PBL visual-only construction proxies retain vertex colors with warm translucent material while unstarted plans keep the original blue ghost, and damage proxies darken rather than replacing all source colors. No new stage geometry or authoritative behavior is inferred.
