# Actual mobile far geometry for already-owned domestic birds (checkpoint B)

The final three managed juvenile roles are documented in
`V1_MANAGED_JUVENILE_R2.md`.

This closes the prepared AG-A09 overcap domestic bird visual cohort without
expanding gameplay or adding any GLB pack targets. The 16 exact owned identities
are already staged, including **11 adult** wilderness capture/managed roles
and **5 dedicated biological juvenile** models. The separate admission
descriptor extends the four managed mammal roles from the earlier checkpoint.
The legacy/developer original R2 names, meshes, files and actor ownership remain
unchanged.

The affected live V1 far renderer previously fell back to existing R1 because
authored R2 was 194–196 triangles, above the 150 far cap. All 16 exact
versioned `_R2_mobile_v1` sibling roles now select **148 triangles** while
the existing animated R1 (482–490 triangles) remains unchanged for near and
mid. Actual far geometry for one of every bird goes **7,814→2,368 triangles**
(5,446 fewer, **69.69%**), compared with the authored but unadmitted R2
3,132→2,368 (24.39%). Native spawn roster remains 96 and all original R0/R1/R2
and 239 motion clips and 218 original bone bindings preserve their authored
identity; no new wildlife populations or animal lifecycle rules are granted.

Pinned Blender 4.3.2 reproduces all 16 prior AG future-art hash receipts with
zero geometric failures. The actual live overlay verifies exact versioned
node, original rig hierarchy/binary prefix, unchanged original materials,
textures and motion keys, new opaque RGBA semantics, normalized skin weights,
UV and triangle quality, RGB range, and exact source-relative ground contact.
No original packs/source files are deleted and no derivative binary is
committed; generation remains part of ordinary Android staging.

Compact V1 still selects **179 pack targets**, developer legacy **213**;
canonical source sum 277,988,256 bytes is below 300 MiB. These 16 GLBs add
170,900 bytes of raw geometry and 170,948 bytes after texture preparation.
Combined with the four previously admitted managed mammals, all **48 actual
ETC2 textures** are byte-identical before/after (5,246,016 bytes). No texture
or material is added. This is exact file evidence, not physical GPU VRAM.

Full canonical Blender geometry wrapper reproduced **106 packs** and verified
all output hashes, 187,936,144 bytes, 111 original geometry source packs.
Actual Godot 4.8 imported all 20 managed models with **499/499** checks,
219,256 finite CPU skin-position samples. The live presenter passed
**246/246 headless** and **266/266 real Mesa OpenGL ES 3.2** checks for
20 models (near animated R1, far exact static R2, actual batch triangles,
identity, uploaded transform, and removal). Python stage, tampering and
adjacent regressions **32/32**. CI also checks every managed capture adult,
five dedicated juvenile roles and remaining existing juvenile render paths;
the full world integration and device test remain separate gates.

Proof: `V1_MANAGED_BIRD_R2_receipt.json`. No physical 3 GB Android FPS, RAM,
thermal or crash-free claim; server GLES software rendering is host evidence.
