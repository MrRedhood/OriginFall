# Selective first-person facility pilots

All building geometry, furniture shapes, layout and gameplay-scale metadata are original OriginFall derivatives created in Blender from the existing facility IDs and footprint records. Original city-builder exteriors are untouched; no ordinary house or story location interior is included.

## Real PBR surface assets

Photographic diffuse, tangent-space OpenGL normal and roughness maps from **[Poly Haven](https://polyhaven.com/)**, [CC0-1.0 asset license](https://polyhaven.com/license). The seven source texture sets are:
- [White Plaster Rough 01](https://polyhaven.com/a/white_plaster_rough_01)
- [Concrete Tiles](https://polyhaven.com/a/concrete_tiles)
- [Smooth Concrete Floor](https://polyhaven.com/a/smooth_concrete_floor)
- [Oak Wood Planks](https://polyhaven.com/a/oak_wood_planks)
- [Clay Roof Tiles](https://polyhaven.com/a/clay_roof_tiles)
- [Wood Plank Wall](https://polyhaven.com/a/wood_plank_wall)
- [Sandstone Brick Wall 01](https://polyhaven.com/a/sandstone_brick_wall_01)

Use only the exact 21 files pinned by URL, SHA-256, MD5 and bytes in `pbr_source_manifest.json`. `fetch_pbr_sources.py` fetches the offline authoring input once, no runtime networking. Source masters retain 1k photographed maps, tinted diffuse to match each facility, real meter-scale UV repeat and independent normal and roughness channels. Runtime derivatives downsample PBR maps to a strict 512-pixel cap, with tangent normals renormalized after filtering. No web thumbnails or unrelated copyrighted renders are redistributed.

## Build and QA

Use `build_facility_batch.sh` with Blender 4.3.2, Godot 4.8, source/system Python Pillow and NumPy installed. The candidate outputs are separate directories (hospital, school, university, barn, greenhouse), .blend packed masters, GLB static room/zone material batches, actual room navigation/collision metadata and source art renders. Binary validation checks exact triangles, actual texture caps, normal/roughness presence, no degenerate triangles and identical counts to export receipts. Godot imports actual GLB plus AABB collision candidates and verifies capsule clearance from outside through open entrance and every declared ground-floor target.

Ground floor only for currently accessible hospital and university wings; upper envelopes are visually complete but inaccessible. Not a real building construction design, not a gameplay-ready navigation/door system, not mobile-certified. Source photo textures remain reusable through the licensed manifest and packed sources. All original IDs remain separate from derivative names.
