# OriginFall V1: safe Android visual staging and texture receipts

Scope: Phase 3 of the V1 Android optimization requested after the visual
audit. Canonical asset sources remain in their original repository paths.
Selected V1 derivatives are regenerated in an isolated directory, never in
place. Legacy and integrated developer recovery builds keep their original
geometry and old visual libraries. A V1 player APK uses only the approved
V1 runtime selection and separate V1 visual registry, not the full art library.

## Source audit (actual exact baseline)
Scanned main source asset tree at
`fd578ad6116e1deff3721c3e2a64d5ede4eb6167`. All runtime GLB metadata and the
single split package were read from actual binary files, not inferred from
asset IDs or rendered images. Split manifest and every chunk SHA-256 verified.
There were no malformed GLBs or images in the 684 logical packages.

| Metric | Measured baseline |
|---|---:|
| Runtime directory total bytes / files | 1,187,101,837 / 1,013 |
| Direct GLB files / bytes | 683 / 1,144,800,760 |
| One split GLB, 3 pieces | 10,533,600 bytes |
| PNG files outside GLBs | 313 / 31,755,068 bytes |
| JSON files | 14 / 12,409 bytes |
| Logical GLBs / binary bytes | 684 / 1,155,334,360 |
| Embedded image records / bytes | 1,441 / 469,991,266 |
| PNG / JPEG embedded records | 1,162 / 279 |
| Embedded dimensions >1024 | 53 |
| Above V1 policy class limit | 466 |
| RGB/opaque base-color-only PNG candidates | 307 |
| Further PNGs used solely in opaque base-color materials with alpha channel/transparency not pixel-verified | 52 |

PNG itself is lossless compressed, not raw RGBA. This is a container/header
audit; pixel-level opacity is not asserted from an alpha-bearing PNG header.
The whole-runtime audit summary records every package's image bytes and
oversize counts at
`world_generation/verification/v1/source_glb_texture_audit_summary.json`.
Reproduce a full per-image report (including material roles and source image SHA)
with:

```bash
python world_generation/tools/audit_runtime_glb_textures.py \
  --root assets/runtime --report /tmp/runtime-glb-audit.json
```

This audit does not decompress an image, execute any asset authoring code,
or change a source. It validates bounded GLB JSON/BIN ranges, image source
bounds and PNG/JPEG/WebP/KTX2/DDS headers. It fails closed on malformed or
unapproved external images.

## V1 staging
From the exact combined core source manifests, the isolated local V1 stage
built all 143 approved GLB sources (151 building visuals, 26 human archetypes,
20 vehicle visuals, 20 core animals, lifecycle and natural vegetation/support
dependencies). These are package counts, not the active simulation entity
count. Shared GLB packs may contain alternate mesh nodes not instantiated in
the V1 map.

| Metric | Measured local combined source snapshot |
|---|---:|
| Approved canonical packs / bytes | 143 / 246,879,352 |
| Verified generated geometry overlays | 103 |
| GLB bytes after geometry derivatives | 241,888,504 |
| GLB bytes after texture derivatives | 194,156,948 |
| Embedded image count | 377 |
| Embedded image bytes before / after texture pass | 103,675,777 / 55,974,253 |
| 3 V1 building card pages | 1,851,892 bytes |
| Runtime data | 13,422,799 bytes |
| Resource icon atlas count / staged bytes | 24 / 5,298,254 |
| Legacy full-gallery WebP sheets staged | 0 |

The V1 stage reduces its selected canonical GLB bytes by 21.36% and embedded
images by 46.01%. It is not a claim that the complete repository has been
shrunk, that every old asset is now playable, or that all staged meshes
are resident. The 1120x800 profession icon atlas is repacked losslessly to
960x960; no image pixels resized, every bound icon rectangle compared byte
for byte. All 422 distinct staged resource icon cells already have maximal
edge 160 px, below 256 px, and atlas pages are at most 1024 px.

### Exact workflow
The core roster, building card index, geometry overlays and V1 citizen
registry are the source approvals. The geometry tools run pinned Blender
4.3.2 and verify exact expected source and derivative SHA-256/size. Generated
files are in a separate root, not the canonical art directory.

```bash
# Fetch listed source inputs into a sparse checkout if required.
python world_generation/tools/stage_android_preview.py --repo-root "$PWD" \
  --content-tier v1 --geometry-root /tmp/v1-geometry --manifest-only

python world_generation/tools/generate_v1_geometry.py --repo-root "$PWD" \
  --output /tmp/v1-geometry --blender /path/to/blender-4.3.2
/path/to/blender-4.3.2 -b -t 1 --python-exit-code 1 \
  --python assets/authoring/citizens/v1_lowpoly/build.py -- \
  --repo-root "$PWD" --output /tmp/v1-geometry --check-expected
python assets/authoring/citizens/v1_lowpoly/verify.py --repo-root "$PWD" \
  --geometry-root /tmp/v1-geometry --check-expected

# Requires Pillow==13.0.0 (CI pin) for bounded image transforms.
python world_generation/tools/stage_android_preview.py --repo-root "$PWD" \
  --source-commit "$(git rev-parse HEAD)" --content-tier v1 \
  --geometry-root /tmp/v1-geometry --output /tmp/originfall-v1-export

godot --headless --path /tmp/originfall-v1-export --editor --import
python world_generation/tools/optimize_preview_texture_imports.py \
  --project /tmp/originfall-v1-export \
  --stage-manifest /tmp/originfall-v1-export.manifest.json \
  --report /tmp/v1-texture-prepare.json
godot --headless --path /tmp/originfall-v1-export --editor --import
python world_generation/tools/optimize_preview_texture_imports.py \
  --project /tmp/originfall-v1-export \
  --stage-manifest /tmp/originfall-v1-export.manifest.json --verify-only \
  --report /tmp/v1-textures.json
mkdir -p /tmp/originfall-v1-export/tests
cp world_generation/tools/verify_etc2_resources.gd /tmp/originfall-v1-export/tests/
godot --headless --path /tmp/originfall-v1-export \
  --script res://tests/verify_etc2_resources.gd -- \
  /tmp/v1-textures.json /tmp/v1-actual-etc2.json
```

Only exclusive image buffer ranges are replaced, and all unrelated glTF
JSON nodes/materials/samplers/accessors plus every untouched binary
bufferView (UVs, skin weights, animation data, indices) are verified identical
against the geometry input. No source model is changed. Resize limits:
1024 for buildings and explicitly named atlases, 512 for standard models,
256 for individual icon/prop images. Downscaled normal maps are renormalized
without channel flips; alpha and packed PBR data stay lossless. Opaque
base-color-only PNGs may become JPEG only if no transparency is proven and
encoding is smaller; otherwise the existing lossless source format stays.
The stage verifies every embedded image's exact extracted source SHA after
Godot import, including a separately registered standalone 3D terrain
detail texture. Alpha-cutout mip coverage is preserved only for uniformly
masked base-color images with the same threshold, not shared data maps.

Android Compatibility enables ETC2 importer support, explicitly sets VRAM
compression and mipmaps for extracted 3D textures, verifies actual
`.etc2.ctex` resources via Godot's compressed image formats/mipmaps, and
uses the imported terrain texture directly instead of an extra readback and
ImageTexture copy. Source/archive/QA/authoring files, split source pieces,
contact sheets, scripts/tests/tools and desktop-only VRAM files are excluded
and checked against APK archive contents. No developer QA or MASTER image
is a runtime dependency. V1 legacy recovery is separately staged; do not
replace original source metadata or delete anything under archives.

## Verification boundaries
Actual Godot 4.8 source image import and ETC2 reimport evidence is recorded
in the stage receipts and CI reports. These compressed file sizes and
RGBA8-equivalent mip estimates are **not** measured resident Android RAM,
VRAM, peak process memory, thermal stability or FPS. Those claims require
actual physical 3 GB Android tests with the gameplay map at 8/12/16 km
windows, camera sweeps, steady-state stock/agent rendering and profiler
overlay. The V1 standalone stage has no native OriginAI library; do not
silently substitute this test for the integrated native developer mode.

### Actual final combined-stage resource result (local headless)
The isolated 143-pack V1 gameplay-source snapshot imported through Godot
4.8.stable.official.6b1d9928d and reimported every texture with VRAM
compression. Both imports exited 0 and had no script/parse/ERROR diagnostics.

- 377 embedded images plus the standalone terrain detail = 378 exact
  extracted images, zero class cap violations.
- 333 actual ETC2 RGB8 and 45 ETC2 RGBA8 images; all 378 resources reopened
  directly as Godot compressed images with complete mip chains and verified
  source dimensions. Zero failures.
- 44 alpha-cutout textures retain mip alpha-coverage at the actual common
  source material threshold.
- Actual compressed `.etc2.ctex` bytes: **75,596,352** (72.09 MiB);
  RGBA8 with full mips equivalent: **534,627,024** (509.86 MiB), conservative
  ETC2 full-mip blocks upper bound **133,673,408**. This is 85.86% lower
  compressed file bytes versus the RGBA8-equivalent estimate, not a
  physical Android GPU or process residency benchmark.

The reproducible local summary is
`world_generation/verification/v1/v1_stage_texture_summary.json`.
The combined runtime source was a local uncommitted snapshot at the time
of this receipt; publication, final APK verification and real Android
runtime validation are separate gates. No completion claim for the
physical 3 GB Android target is made from these imports.
