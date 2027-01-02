# AS-F28 — Sliding window GLES benchmark

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

An EGL pbuffer renders instanced synthetic triangle fans at 1,600, 480 or 160 triangles per citizen. A half-open 12 km square streams 128 m columns with a 640 m view radius and 640 visible citizen cap. The 120 measured 320 × 180 frames follow 12 warmups and include glFinish.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F28/run.py
```

## Limits

Requires Linux libEGL and libGLESv2. Software rendering and Python peak allocations describe this process only. Synthetic geometry omits materials, animations and GPU memory accounting.

## Next step

Repeat on a physical phone using actual character meshes, GPU allocation counters and animation workloads.

## Visibility order

The 32 m step visits four positions inside each 128 m column. Precompute nearest-first batches for each position using squared centre distances. Compare every order with a wider reference search and count measured frames that reach the 640-instance cap. The script refuses optimized Python before initializing EGL because validation depends on assertions.
