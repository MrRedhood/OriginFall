# Living-world view boundary (version 1)

This is a Godot-side read-only display adapter for the existing local
nonhuman ecology and plant owner. It is not OriginAI integration and it does
not change any animal or plant behavior, lifecycle, care, gathering, stock,
save representation, or deterministic scheduler. The living-world host still
owns the local simulation schedule and authority lifecycle.

## Contract

`OriginFallLivingViewSource.configure(world, ecology, plants)` holds weak
references to matching local owners only. `wildlife_snapshot(lat, lon,
radius_m, limit)` returns `ok, version, world_seed, tick, rows` with exact
signed world seed as a decimal string and an authoritative integer tick.
It exposes at most 24 visible actors within 450 metres, using the same
deterministic neighborhood selection, carcass visibility, native action,
nursing fallback, growth and animation-sequence logic as before. Zero limit
returns an empty result; invalid coordinates, excess radius/limit, missing
owners or non-finite presentation coordinates fail closed.

Each drawing row contains only stable actor ID, actual visual and taxon
model IDs, bearing/current action, life-stage/age/health/group count
observation, juvenile model/fallback/growth selection fields, action
sequence, and a render-local Vector3 position. The provider uses exactly the
prior altitude rule for land, aquatic and flying actors, and strips the
geodetic position and private nested actor fields after projecting. The
legacy full `visible_snapshots` compatibility reader is not removed, but the
actual living-world host uses its new scalar-only render path rather than
duplicating complete actor records. The render rows never contain care,
lifecycle dictionaries, owner references, stored goals, stocks, or
authoritative objects. The presenter may shallow-copy the resulting scalar
row safely as it adds the render-only distance-detail selection.

`plant_observed(id)` is an exact seeded-plant lookup only: current stage,
finite remaining edible units and finite remaining wood units, or empty for
unknown/decorative objects. The plant owner returns these three scalars
without copying habitat, growth internals or the plant table. The existing
actual profile tap path now calls `living.inspect_observed("animal"|"natural",
id)` rather than inspecting raw plant state or the actor array from the
preview. Animal inspection uses the current published drawing rows; the
host blocks plant inspection during the materialization-worker read window.
The existing watched-plant visual cache still uses scalar stage/scale reads
inside the owning living-world host. No extra vegetation records are created
or authorized by the display adapter.

On validated independent restore the local host binds the new owner view
before swapping the authoritative references. Visual focus rebases clear
render snapshots, not identities. The view source cannot outlive its owner
through strong owner references.

## Future integration

A future Godot-side OriginAI adapter can implement this bounded snapshot
contract from its existing authoritative spatial query and visual model
registry, mapping world coordinates into the renderer's current local
anchor. It must obey the same no-authority-write and valid main-thread
read-window requirements. It need not send its internal animal/social/
household state or full inventory records to the view. The player-facing
profile panel consumes selected observations, and geometry remains owned by
the existing presenter/checked assets. This is a seam, not a wired, tested
native OriginAI provider; native commands, ownership, simulation scheduling,
and cross-engine world lifecycle still need separate integration. Respect
the existing building provider's analogous API boundary.

## Verified

Actual reference-seed Godot 4.8 headless scene, imported assets, real
terrain, 25 streamed chunks, authoritative materialized animals and
plants. New `verify_living_view_boundary.gd` compares every approved scalar
and final render-local position against the former projection for all
selected actual animals, checks version/seed/tick, mutation isolation,
bounds/excess query rejection, weak owner expiry, stock-only plant projection,
and a real displayed plant selected by the virtual camera and opened in the
profile panel. The exact world state hash remains unchanged. It also runs a
real temporary background thread fixture to verify the host plant-read gate;
the fixture intentionally performs no ecology mutations.

The actual eight selected reference actors produced 11,841 bytes when
JSON-stringifying the previous full copied rows versus 3,634 bytes for the
projected display rows (~69.3% smaller serialized representations, including
projected positions). This is a payload-size observation, not measured
Android RAM/FPS or a whole-world save-size claim.

The original profile-click regression fixture was stale after the earlier
camera gesture change: it bypassed raw `_input` by invoking only
`_unhandled_input`. This was reproduced unchanged on the baseline (8169
checks, two click/content failures). The fixture now dispatches normal
InputEvents through Godot's input path at an uncovered viewport target;
previous click/content and all other assertions are preserved.
