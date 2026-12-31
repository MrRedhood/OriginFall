# AG-A10 — Building Alignment & Embedded Texture Audit

- **GLB packs scanned:** `207/207` (`invalid=0`)
- **Total runtime building GLB bytes:** `456,385,096`
- **Meshes checked:** `12,003`
  - `Y_min` within `0 ± 0.001 m`: **`8,285`**
  - `Y_min < -0.001 m` (below ground / foundation candidate): **`3,402`**
  - `Y_min > +0.001 m` (floating / raised): **`316`**
  - `|center X/Z| > 0.5 m`: **`2,626`**
- **Packs with misaligned `Y_min`:** `96`

## Embedded Textures

- **Images checked (PNG/JPEG headers):** `381`
- **Over 1024 px (`cap violation`):** **`0`** (`packs=0`)
- **513–1024 px (atlas tier):** `187`
- **Non-power-of-two:** `60` (`packs=30`)

## Materials & PBR Slot Usage

- **alphaMode totals:** `{'OPAQUE': 207}`
- **PBR texture slots:** `{'baseColorTexture': 193, 'normalTexture': 188}`
