# Deterministic geography startup cost

Reference and newly generated worlds use the same exact feature/environment build rules. The reference atlas is loaded from the packaged verified compressed data; its named features and environment are still generated, not replaced with a hidden cache. New seed generation still runs the existing priority-flood atlas generator. No feature identities, RNG stream, seed, rendering, resource ownership or world area change.

- Feature scan borrows the immutable packed atlas rather than repeatedly fetching a dynamic property; computes the same latitude-eligibility predicate once per row; avoids temporary membership arrays in the hot cell loop.
- Environment scan uses the same latitude/longitude trigonometric expressions with Float64 row/column reuse. Sparse exact lake-neighbor marks replace repeated four-neighbor dictionary queries. Ocean coast checks preserve wrapped longitude and clamped latitude, avoiding per-cell temporary vector arrays. Typed packed counters preserve every profile count. Landmass flood traversal retains the same left/right/up/down order and IDs without a temporary neighbor array.
- The additional temporary lookup data is about half a megabyte (500,000-byte lake-neighbor mask, 16,000 bytes of longitude trigonometry, 1,024 bytes of counters, and 500-byte latitude eligibility). This is bounded by the existing fixed 1000×500 atlas, not by hypothetical planetary area. No new persisted cache or data dependency.

## Evidence

Godot 4.8 Linux x86-64 isolated sequential alternating AB/BA six-pair reference geography builds (actual features + environment, excluding rendering):

| Phase | Old median | New median |
| --- | ---: | ---: |
| Named features | 1087.884 ms | 642.239 ms |
| Environment and landmasses | 1747.267 ms | 695.209 ms |
| Combined, median of per-run sums | 2844.117 ms | 1411.460 ms |

Combined measured speedup about **2.01×** (50.4% shorter), with exact reference atlas/environment hashes in all twelve runs. These are Linux host timings with other development activity, not measured physical Android startup, CPU or FPS.

`tests/verify_geography_build_performance.gd` compares the reference seed 20261227 and actual positive/negative generated seeds 1234567 and −90210 against immutable core10 baseline hashes pinned in `tests/fixtures/geography_build_hashes.json`. The fixture captures all complete named feature arrays, feature quota, packed forest and river cells/width, provinces and counts, landmass cells and records, full map bytes and 101 sampled seasonal locations per seed. All fields verified byte-identically on the tested Linux Godot runtime. Pinned full-precision samples are host regression evidence; cross-platform floating-point identity has not been asserted.

Run the host fixture:

```sh
godot --headless --path . --script tests/verify_geography_build_performance.gd
```

Independent runner registration: `tests/verify_geography_build_performance.gd`, completion marker `GEOGRAPHY_BUILD_QA `, timeout 240 seconds. Do not change these hashes for an optimization; update them only for a deliberate, documented geography/canon change.
