# OriginAI local geographic presentation frame, v1

Implemented in `world_generation/game/scripts/originai_local_coordinate_frame.gd`;
verified independently of native gameplay integration. OriginAI source baseline
`ad740b210c5d82285621ce61ac91394a8c261727`, OriginFall baseline
`2b81786c9487cd5ea452e1360cb51dd95f893cb5`.

The actual native spatial engine has integer cell coordinates in
[-20,000,000, 20,000,000), each 100 m, 32 cells per chunk. Its planar
addressable square has 16 trillion km², not the surface of OriginFall's
spherical 10 trillion km² planet (radius 892,062,058.0763855 m).
There is no global distance-preserving bijection between the two.
The same seed does not make their terrain, resources or routes identical.
Do not change either engine's canonical area or silently scale native distances.

## Local frame and immutable identity

A host may explicitly negotiate a single local geographic presentation frame
with an integer native anchor cell and OriginFall spherical anchor. Version 1
defines native +x east, +y south (Godot +z at the tangent anchor), 100 metres
per native-cell centre and a bounded radial extent of up to 1,280 cells
(128 km). The frame is independent of camera location. All offsets are
calculated in scalar double precision and passed to the actual OriginFall
`Planet.geodesic` function. The inverse returns only an exact centre within
a 0.1 m numerical tolerance; it cannot issue a gameplay command. The exact
poles cannot be chosen as anchors because east is ambiguous; antimeridian
wrap is supported.

Use `describe(planet, native_world_key, native_seed_u64, origin, latitude,
longitude, radius_cells)` and `bind(planet, descriptor, expected_key,
expected_seed)`. The host must supply the actual stable native-world key
and canonical unsigned-decimal seed (not an inferred seed relationship).
The descriptor stores actual OriginFall signed-decimal seed, atlas and
environment SHA256, generator/environment/flora revisions and flora contract.
The anchor is serialized as fixed integer picoradians; origin and radius
are integer cells. Validation computes hashes from the actual loaded/generated
planet at bind, not on the render path. A stable frame fingerprint derives
from the normalized ordered fields. A changed save, geography, native key,
seed or revision requires an explicit verified rebind; reject mismatches.
The frame does not mutate terrain or either simulation. Copy its descriptor
into future versioned integration metadata; no legacy-save migration or
replacement of existing independent save state is implemented here.

`project_page` consumes the copied existing CitizenPageAdapter result,
not a native handle. Max 100 records, including unbound, stable entity IDs,
name and native cell unchanged; explicit geographic latitude/longitude and
frame fingerprint on supported in-bounds rows. Out-of-frame records remain
explicitly unbound rather than stretched, wrapped, teleported or dropped.
Malformed duplicate IDs, incorrect native-world keys and invalid pages fail
atomically. Coordinates remain geographic scalars until projected against
the current rendering anchor. No full-planet allocation or float32 global
coordinate positions.

## Verification

Actual Godot 4.8 headless test `character_qa/verify_native_coordinate_frame.gd`:
4,653 checks, zero failures and no script errors. The test generated an
actual seed-42891 globe, validated real atlas/environment hashes, seven
anchors including ±89.9999° latitude and both dateline edges, 1,113 actual
cell-centre projections and inverse round trips, radius and native limits,
forged descriptor rejection and camera independence. Maximum observed
anchor-distance error about 0.0565 m near poles. It also projects the prior
actual compiled native citizen page fixture and verifies identity and counts.
The receipt is `verification/integration/native_coordinate_frame.log`.

## Explicit outstanding gates

This is a geographically sound **local presentation** mapping, not a shared
terrain engine, a world save migration, or actual native game integration.
No terrain equivalence is asserted. Before making native movement or resource
commands visible, choose a single authoritative geography or implement a
versioned validated external terrain source for native chunks. Compare actual
water/terrain and movement constraints; verify resource units, transactions,
world/clock/save authority and multi-frame travel. Never silently render a
land traversal through a lake or fabricate a common world from matching seed
strings. Larger geographic extents and planetary LOD require separate
designed semantics. Physical Android performance remains unverified.

### Actual native versus spherical terrain diagnostic

Host-only `native/integration/verify_spatial_snapshot.c` was compiled
against the exact OriginAI ad740b2 rebuilt release and its public v20 headers.
It created an explicit synthetic test world at seed 42891, performed actual
wood gathering and an owned deposit, captured both resource arrays for the
entity and settlement, and selected a bounded page of 25 actual native chunks
(12 impassable water chunks, 13 native land chunks) from 103 bounded queries.
The before/after capture state hash matched exactly. The retained
`verification/integration/native_spatial_snapshot.json` is real native
output, not generated mock data. `character_qa/verify_native_spatial_snapshot.gd`
generated the actual same-seed OriginFall planet and a dry grassland anchor;
using the verified local frame, it compared five actual OriginFall cell centres
per native chunk (125 samples). All 125 happened to be dry in that local area:
**12 of the 25 selected native chunk observations contradicted the OriginFall
wet/dry surface**. This is a deliberately selected diagnostic page, not a
representative planetary mismatch rate. Its 103 Godot checks passed and it
never authorizes movement or declares terrain equivalence. See
`verification/integration/native_spatial_terrain_audit.json` and
`native_spatial_snapshot.log`. The mismatch is genuine evidence that even
an equal seed and compatible local scale do not align the two world generators.

A future native terrain authority needs actual versioned cell-level access
or a common world generator; chunk-wide overrides alone cannot represent
narrow watercourses and mixed surfaces correctly. Do not overwrite native
chunk data from these sampled observations or treat sampled agreement as
global navigation validity.
