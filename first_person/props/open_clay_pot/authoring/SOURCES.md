# FOD-000005 — open clay cooking pot, first-person candidate
Existing OriginFall canonical cooking-pot ID and original runtime art remain unchanged.
Original pack `assets/runtime/food/Food_Exterior_Props_001.glb` SHA-256
d010edfbe2906ebf1a847cb393352548e9c2719b26a6bcec6856ae5896abfade.
Existing source is an open terracotta vessel with two loop lugs and dark foot.
[Poly Haven Ceramic Pot](https://polyhaven.com/a/ceramic_pot) by Aron Łyczek,
[CC0](https://polyhaven.com/license), is a lidded fused scan. Exact downloads
are pinned in prop_source_manifest.json. We removed the lid by cutting the fused
scan, welded a rounded rim and closed wall/bottom into a genuinely open cavity,
preserved source wear/normal detail and matched original terracotta palette.
New interior has original authored UV-compatible clay albedo and normal maps.
Independent tests inspect real binary triangles, downward ray intersections at
five points in every LOD, texture bounds and actual Godot scene imports. This
is a static asset candidate, not a recipe, heating or inventory implementation.
