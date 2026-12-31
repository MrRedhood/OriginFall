# V1 building geometry to imported Android texture reconciliation

Current independently measured building roster (as of feaa421, unchanged in candidate e8093c8): 151 physical buildings, 41 packs, 76 embedded images. No new art or runtime modifications were made. The exact current candidate had no published push run at the check; do not treat the historical APK as a fresh candidate approval.

Downloaded GitHub Actions actual V1 build report artifact [18288626247](https://github.com/MrRedhood/OriginFall/actions/runs/52863545718/artifacts/18288626247), main run 52863545718 at source 07495641b0ed300a2bc020c1827d5327bc247da7. ZIP SHA-256 matched the GitHub digest: bf14498e849f8f4d474e505bb00087f0f9742e1ac60b81e244e4c0b28a062cbc (700,129 bytes). Actual stage manifest, texture report and Godot loaded-resource report were extracted and reconciled. For all 41 building packs, canonical input SHA and post-geometry SHA match the newly measured source/geometry SHA exactly. Stage receipts link the same geometry SHA to texture derivative SHA and actual staged binary SHA. The old/new dimensions match the per-pack geometry and import inventories, and all imported texture paths match actually loaded compressed Godot resources and full mip-chain dimensions.

- 76/76 selected building pack embedded images: 39 at 512², 37 at 1024²; zero cap violations; 3 textureless packs.
- Before texture processing: 27,346,511 embedded image bytes. Afterwards: 27,156,124 bytes. 75 unchanged, 1 opaque albedo converted from PNG to JPEG, no downscale necessary in this building subset.
- Loaded Godot ETC2 building subset: 76 actual compressed textures, 32,685,584 ctex bytes, versus 261,444,848 bytes theoretical RGBA8 mip equivalent. The 76 source-count units match 76 imported resource paths one-for-one.
- Entire historical V1: 174 selected stage packs, 221,781,168 staged GLB bytes, 462 loaded compressed ETC2 textures (461 embedded, 1 terrain), 89,495,472 actual ctex disk bytes versus 645,775,968 theoretical RGBA8 with mips. No texture cap violation; Godot 4.8 gl_compatibility resource QA passed.
- Checked 1,057 stage target/runtime-source/required texture paths: zero forbidden authoring, QA, archive, Blender source, Python, split, contact sheet, MASTER, or verification/tool filenames. These are staged target paths, not sparse-checkout preparation inputs (which legitimately include authoring and QA source for generation/proof).
- Actual historical [build job](https://github.com/MrRedhood/OriginFall/actions/runs/52863545718) step “Export and statically inspect all V1 single-ABI Android APKs” passed and all 3 checked APKs were uploaded. The executed verifier explicitly rejects authoring/QA/tool/archive/MASTER/Blender/Python/split/contact files and desktop-only texture resources, and requires every ETC2 path. We inspected the stage/texture receipts and step status; the individual APK ZIP central directories were not downloaded in this check.
- Current e8093c8 unchanged from feaa421 in runtime asset, V1 geometry/core manifest, export preset, stage/export verifier and texture files; all 3 current Android export presets include the required exclusions. Exact current CI export still must complete; physical device GPU/RAM/FPS unknown.

Machine-readable pack-level reconciliation and independent check script accompany this working note. No discrepancy requiring runtime correction identified. No device-VRAM or APK-size statement is inferred from ctex bytes.

Reproduce from a freshly downloaded exact historical CI artifact (the tool validates the ZIP digest and report identities):
```sh
python antigravity/tools/ag_a10_export_reconciliation.py --artifact /tmp/v1-report-18288626247.zip --geometry-report antigravity/audits/AG-A10/v1_model_audit.json --out /tmp/v1-export-reconciliation.json
```
The full pack-level historical evidence is at `antigravity/audits/AG-A10/v1_export_texture_reconciliation.json`. This is an explicitly historical cross-check, not a new release result.
