# Exterior-only distinct residential close-view candidates — batch 1

Three existing OriginFall visual IDs have separately authored exterior-only
variants. Original visual packs, original manifest hashes, and actual R0
bounds are recorded in source_shapes.json; no ordinary-house interiors,
rooms, story locations, or gameplay are added.

- BLD-001301 Hot Sand Desert Adobe Courtyard Home: warm adobe plaster,
  flat lime roof with east lookout, teal closed doors, timber vigas and
  courtyard entrance slats; exterior-only courtyard.
- BLD-001351 Granite Highlands Alpine Stone Cottage: closed stone shell,
  steep tiled gable roof, chimney, raised stone footing, oak shutters,
  prominent gabled porch and exterior rainwater pipes.
- BLD-001281 Temperate Deciduous Bamboo Family House: closed bamboo panel
  shell, green culm cladding and visible internode details, raised timber
  deck, cross-gabled red clay tiled porch roof and railings.

Original nominal footprints and heights are derived from the actual source
GLB bounds, verified independently against transformed Godot vertices.
Photographic PBR maps are exact pinned Poly Haven CC0 downloads, including
[Granite Wall](https://polyhaven.com/a/granite_wall) and
[Bamboo Wall 02](https://polyhaven.com/a/bamboo_wall_02). All seven used
texture sources and exact bytes/hashes are in selective_pbr_source_manifest.json.
Editable masters retain packed source maps; runtime maps are 512/256/128 pixels
with original PBR assignment and texture detail. This is an isolated art
candidate batch; no default Android export, no playable interiors, no
construction or collision logic, and no observed physical device FPS claim.
