# Seeded atlas startup optimization

The procedural 1000×500 atlas generator now reuses the exact row-invariant temperature and aridity arithmetic. Coastal seeding, accumulated runoff and final coast classification use the same wrapped left/right and bounded north/south neighbors without allocating a temporary four-neighbor array for every relevant cell. The priority flood, ordered heap comparisons, random draws, owner assignment, disjoint exact ocean quotas, and atlas layout are unchanged.

Measured four alternating AB/BA pairs, three actual seeds per run, on isolated Godot 4.8 Linux x86-64. All eight generated 4,000,000-byte atlases for each seed matched the original exact SHA-256.

| Seed | Previous median | Candidate median | Time reduction |
|---|---:|---:|---:|
| 1234567 | 4094.118 ms | 3652.422 ms | 10.8% |
| −90210 | 4396.830 ms | 3411.082 ms | 22.4% |
| 20261230 (merged basin branch) | 4307.788 ms | 3437.824 ms | 20.2% |

The existing pinned geography regression verifies full downstream feature/environment/sample hashes on positive and negative seeds and now pins the exact merged-basin atlas bytes as well. No new dependencies, cache files, persisted state, or extra planet allocation. Host timings are not physical Android performance; concurrent software emulator work means these are observational comparative host measurements.
