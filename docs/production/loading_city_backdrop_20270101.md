# OriginFall modern city loading backdrop (refined)

Rendered in Blender 4.3.2 Cycles CPU from 49 exact existing OriginFall game visual identities / 601 placed original mesh instances, including original modern asphalt roads, boulevard, quay, streetlights, towers, mixed-use apartments, shops, cultural buildings, harbor residences, actual modern civilian cars/buses and ferry, and original trees. Only untextured environment staging (ground, junction patches, lot/park courts, river, camera and lighting) is newly arranged for the still.

Sources are user-project GLB files, not externally sourced art. Sparse checkouts can read a source pack from its exact committed Git blob with the reproduction script. Each used source node's pack path and SHA-256 appears in the generated manifest, together with instance count. Source meshes, material assignments, archive packs and gameplay data are not modified.

Regenerate:

```sh
blender --background --factory-startup --threads 6 --python tools/render_loading_city.py -- /path/to/OriginFall /tmp/originfall-city.png CYCLES
python tools/finish_loading_city.py /tmp/originfall-city.png world_generation/game/ui/loading_city.webp
```

The 1280 × 720 WebP is a still, not a live 3D startup scene. It uses no external textures, music, or third-party generated image. Gentle lower-third darkening is intended for readable progress text and bar.
