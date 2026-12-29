# PLT-000201 — flowering Jacaranda candidate

Existing canonical OriginFall visual ID and original source are unchanged. Original
runtime reference pack: `assets/runtime/flora/Forest_Coastal_Ornamental_Flora_019.glb`;
SHA-256 1f52afd7f610e22281ef8f9b785922db7b2f20c8ed7f3b34748292c7b04e7539.
The original runtime R0 has a pale lilac flowering canopy. The actual licensed
source is the [Jacaranda tree](https://polyhaven.com/a/jacaranda_tree) by Rico
Cilliers (guidance Rob Tuytel), [CC0](https://polyhaven.com/license); the exact
file hashes and byte lengths are in the source manifest. The supplied green tree
geometry includes woody branches, trunk and leaves. Its 1K glTF actually contains
3,863,832 triangles, despite a lower website summary; only the editable woody
structure is retained and reduced. The flowering canopy is authored independently,
not simply recolored leaves. Five-lobed trumpet panicles are modeled in Blender,
rendered into a packed transparent atlas and anchored to the actual source branch
and leaf positions. Botanical reference for the lavender flowering and leafless
bloom: [NC State Extension](https://plants.ces.ncsu.edu/plants/jacaranda-mimosifolia/).

Near and mid runtime assets preserve actual PBR bark/branches, alpha-cutout
petal surfaces and nested deterministic subsets. R2 is a distant-only three-view
impostor baked from the real R0 asset, not a close-range 3D mesh. No gameplay,
weather, resource, collision, spawn or original city-builder data changes.
Physical Android and live game integration remain unverified. No artist asset
is redistributed except the CC0-derived components and our own authored files.
