# Founder R0 refinement: five existing canonical human appearances
This is a visual-quality pass, **not** five new asset definitions. Om, Mira, Ananya, Kavya and Ishita retain their exact existing appearance IDs, identity bindings, ages, clothed body silhouettes, equipment and 18-bone rest skeleton. No names, canonical biology, simulation rules, or private NPC state were added.

## What changed
The original close body was retained, including connected tunic sleeves, trouser geometry, hands, footwear, fitted collar, body material parameters, and skinning. The close head and neck are a new continuous sculpt: lower jaw, cheeks, brow, nostrils, nose bridge, lips, ears, orbital shapes and continuous collar transition vary individually. Eyes use a bounded small curved aperture with sculpted rounded lid bands; hair uses a different hairline, crown, side sweep, knot or braided volume appropriate to each established appearance. This is original game-scale stylized realism, not a photographic face scan. At extreme close-up the procedural eye and hair topology still have approximations. In the actual profile/rear gallery Om has a small high knot, Mira a longer tied/braided fall, Ananya a short crop, Kavya a low rounded knot and Ishita a swept dark fringe. The two short hairstyles can still read similarly from behind at small scale; their frontal hairlines, complexion, profile and original body archetypes remain distinct.

Each head has one compact PBR atlas material with original albedo pigmentation, directional hair/fiber and skin micro-normal detail, individually authored eye/iris and eyelid tones, and roughness. The five 512×512 atlases each have three maps; all are embedded inside editable, packed Blender sources and the GLB. Original body materials and textures remain identical. No external images, facial scans or copied art.

| Founder | Existing appearance suffix | Final R0 triangles | R1 triangles |
|---|---|---:|---:|
| Om | male-01 | 8,552 | 500 |
| Mira | female-01 | 8,712 | 500 |
| Ananya | female-02 | 8,412 | 500 |
| Kavya | female-03 | 8,604 | 500 |
| Ishita | female-04 | 8,444 | 500 |

The face material consolidates new high geometry into one surface. Total character R0 surfaces are seven (compared with eleven original). Standard R1 mesh arrays, joint rest matrices and every native idle/walk sample channel are byte-identical to the original, validated by the GLB packer. Existing original clothing/body triangle position, UV and normal sets, and vertex skinning sets remain exact regardless of exporter array orders. The five combined packs add 1,309,080 source GLB bytes; the new 15 mipmapped atlas maps produce 2,622,420 actual ETC2 .ctex bytes and a conservative 16-byte/block mip upper bound recorded in the machine-readable report. The full staged collection remains 73 checked packs and 72,943,036 bytes under the existing 96 MiB stage cap. GPU residency and FPS on physical Android 7 / 3GB phones remain unmeasured.

## Source and runtime
* Editable packed source: `assets/blender/citizens/overrides/<appearance-id>_REFINED.blend`; baseline all-hominin source is preserved.
* Exact existing runtime pack path: `assets/runtime/citizens/SPC-000001/<appearance-id>.glb`.
* Reproducible pipeline: `assets/authoring/citizens/founder_refinement/`.
* Registry changes are additive using `apply_founder_refinement_registry.py <repo-root> <manifest>`, then the existing normalized registry builder. No new citizen archetype.
* Existing raw authoring registry records preserve original founder mapping and body material semantics; new close atlas evidence is explicit.
* The old static/native hominin verifier remains strict for unchanged models and accepts only explicit 512² founder-specific atlases.
* The generation and exact graft workflow expects the original baseline packs, which can be reconstructed using the original SHA-256 values from the manifest and repository history. Run the pipeline in an isolated candidate root with the original authoring files and baseline registry available. Do not regenerate arbitrary citizen packs in a working game checkout.

## Verification
The machine-readable `founder_refinement_manifest.json` records exact SHA-256 values, bytes, material names, per-tier triangle/vertex counts, texture hashes and bind errors for all five models. `founder_refinement_qa.json` and `founder_refinement_test_evidence.txt` report actual results. The tests cover original low-tier/native animation arrays, continuity and packed atlas source reopening, visibly connected garment topology, zero tunic/trouser intersection in 25 representative walking poses, actual Godot imported PBR texture dimensions, exact animated bone poses, finite bounded CPU skinning, unchanged 46-model hominin/elder regressions, registry rebuild equality, and actual mobile-format ETC2 compressed mipmaps. Camera gallery images are actual imported Blender renders, not generated concept art or hardware performance evidence.

Matched source-render evidence lives in docs/assets/previews/founder_refinement_matched.jpg, founder_refinement_body.jpg and founder_refinement_profile_back.jpg. No render treats an image mockup as actual 3D work.

Player-visible placement/animation still uses the existing bounded citizen renderer. Actual source geometry and native clip imports were tested, but there is no measured physical Android performance or claim that these five portraits are photorealistic.
