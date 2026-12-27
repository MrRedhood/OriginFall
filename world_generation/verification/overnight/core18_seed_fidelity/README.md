# Core18 independent seeded-world and habitat evidence

Published source commit: `a280461eb120cca3ee6df24f14ee398a7d3ed4f3` (tree `d8249dd515094957bab2787f088b0f35ccdc4265`).

Developer-only host tests executed in Godot 4.8 (Linux) against the exact staged Core18 source, using external scripts and separate user-data directories. Source checksums remained exact after execution. No GLBs were imported or rendered, no repository source was changed, and no OriginAI code was touched.

## Seed/habitat stress

**392,127 individual assertions passed (zero failures, exit 0).** Ten canonical signed seeds: 1, -1, 3, -3, signed 32-bit limits, two nearby long positive seeds, and signed 64-bit limits. For each seed independently generated revisions 0, 1 and 2, and a second fresh revision-2 world. Every atlas, environment, named feature and 31 seasonal geography samples fingerprint matched the corresponding historical revision-1 record and replayed exactly. All ten atlases, environment, feature and sample fingerprints were distinct across seeds.

The area is defined metrically by a 10 trillion km² spherical surface and 500,000 equal-area atlas cells. Each tested seed retained exact land and ocean cell counts 375,000 / 25,000 / 35,000 / 65,000 (7.5T km² land and oceans of 0.5T, 0.7T and 1.3T km²). Every seed retained 325 mountains, 653 rivers, 342 freshwater lakes plus 542 other/saline lakes, 5,683 forests, 7,894 deposits, 3,452 exterior-only caves and 5,942 rocks. All 24,836 named geographical objects were unique within each world; six seasons also had unique names. The largest mountain was exactly 230 km high and largest forest exactly 10 billion km² in all ten seeds.

Across 136 bounded actual 128m natural chunks per revision, 2,673 legacy primary/geology/detail rows stayed identical. Supplemental plant rows increased from 133 (revision 1) to 156 (revision 2): 23 valid newly occupied legacy-empty slots; existing supplemental slot identities/positions stayed exact, although revision 2 may choose an added eligible species at such a slot. Independent habitat/pick checks confirmed the same 12% legacy-empty density threshold, exact province/climate/altitude/moisture/salinity rules, and all four added woodland species (ash 4, elm 4, poplar 5, cedar 23). 8,524 actual fauna candidate checks preserved their sampled domain and native-management eligibility. These are bounded sampled candidate evaluations, not a global population or flora census.

## Feature consistency

**5,208,895 individual assertions passed (zero failures, exit 0).** Ten new independently generated revision-2 worlds with the same seeds matched all ten atlas hashes again. Actual features checked: 56,830 connected nonoverlapping forests / 686,313 assigned forest cells, 6,530 rivers / 2,596,446 total path steps including overlapping downstream segments, 78,940 terrain-specific metal deposits, 34,520 eligible exterior-only cave entrances, 59,420 eligible rocks, 3,250 mountains and 8,840 lakes. All forests obeyed actual equal-area cell totals, species/terrain class and unique index ownership; each river drain step connected to its named ocean mouth. Deposits matched the specified procedural geological material/asset categories and bounds; cave and rock sites met generator eligibility rules. These are game-balanced geographic rules, not a scientific geologic or botanical simulation. The test does not materialize the full planet in memory.

## Reproduction

From the repository root using the exact Core18 source and Godot 4.8:

```sh
E="$PWD/world_generation/verification/overnight/core18_seed_fidelity"
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path "$PWD/world_generation" --script "$E/verify_seed_stress_rev2.gd" -- "$E/previous_rev1_fingerprints.log"
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path "$PWD/world_generation" --script "$E/verify_feature_fidelity.gd"
(cd "$E" && sha256sum -c SHA256SUMS)
```

The logs are original complete passing runs; individual seed hashes/timing values and aggregate assertions are available in `summary.json`. Host generation timings are observations only, not Android build/runtime/FPS or physical-hardware certification.
