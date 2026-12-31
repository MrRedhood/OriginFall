# Exact existing developer-only census and timber-tank cards

Rendered the actual named original R0 mesh only, with Blender 4.3.2 CPU Cycles, neutral three-area-light orthographic studio, transparent film, preserved authored materials/vertex colors/UVs, no model mutation or added scenery. Actual pre-reset renderer verified exact source pack SHA before/after and original/imported triangles 696 + 354 = 1,050. The 256px RGBA PNGs were visually inspected, reduced to 128px using Lanczos, encoded lossless WebP, and decoded to prove identical pixels and non-clipped alpha.

| Plan | Exact original visual | Render triangles | Card bytes | Card SHA256 |
|---|---|---:|---:|---|
| BLD-930005 | BLD-006851_R0 | 696 | 10,474 | 4021121e520a10f0d1265aa39d867ae88cc2c0046ab6f2f0eef68bdf56e65418 |
| WTR-000023 | WTR-000023_R0 | 354 | 9,226 | 01f7644e154b90314d3be4510d2cbcba8d604c92a9d9d6e2f8cc4486d2262e47 |

Total 19,700 bytes. Both cards restored bit-for-bit after cloud reset from the already verified Git blob checkpoint. The source hash-checked staging and UI routing are developer-only; the compact V1 roster/manifest remains unchanged. Prior actual imported developer stage passed DEVELOPER_EXACT_CARDS_QA 16/16 and explicit staging path set comparison: legacy407→409 (exact two cards), V1 406→406 (identical). Core actual authored R0 clips/geometry and stock/research ownership remain unchanged.

Render and encoding recipe was reconstructed after reset from the successful parameters and re-executed on the exact original source pack hashes. Both output WebP files matched the original bytes via cmp (2/2, 19,700 bytes). Actual render checks confirmed unchanged source hashes and 1,050 triangles; encoding confirmed two 128×128 RGBA files. Reproduce with the full canonical source tree (not a partial code-only checkout):

```sh
blender -b --factory-startup -t 2 --python-exit-code 2 --python world_generation/tools/render_exact_developer_cards.py -- --repo-root "$PWD" --output /tmp/originfall-card-renders
python world_generation/tools/encode_exact_developer_cards.py --renders /tmp/originfall-card-renders --output /tmp/originfall-card-encoded
```

Compare image SHA256 to the exact committed card artifacts above. Different Cycles builds/platforms may render slightly different pixels, so the already recovered verified raster files are authoritative for export. No physical device visual/performance claim.

### 02:26 IST combined regression correction
An independent runner baseline caught two obsolete timber UI assertions (previously an honest generic Water symbol). Updated them to require the **actual exact imported R0 thumbnail**, resource path/identity, 128×128 dimensions, physical touch bounds, and unchanged raw-water ownership. Profile text now distinguishes an available exact developer R0 build card from the fallback schematic if the raster is unavailable. Actual combined imported stage `TIMBER_RAW_TANK_QA` 72/72, census shortcut25/25, exact cards16/16; original tank footprint/role/save fingerprint unchanged. The original d752 test passed under the old symbol; the newer oracle is strengthened for the actual changed art, not a waived failure.
