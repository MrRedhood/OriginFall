# Seeded geographic native settlement (experimental, source selection v1)

The main menu offers three distinct ownership modes: the existing independent planet; the ordinary planar OriginAI native settlement; and geographic local experiments (fixed approved source or generated seed). **Seeded geographic settlement** requires the additive native local-terrain contract schema 1. It is opt-in, never replaces the default path, and never reads or rewrites the independent world save.

## Play and ownership

Enter a nonzero canonical signed 64-bit decimal OriginFall sphere seed, or use the randomly initialized seed entry. Generate & start creates a candidate using the existing actual planet generator, then asks the native engine to create the canonical five founders. The input is locked after native world installation. Citizen autonomy, stocks, collection, construction, calendar, checkpoints, and all game-state mutations belong exclusively to OriginAI. The sphere generation object is released once its immutable local frame binds to the new native runtime key. There is no second simulation or inventory.

The native RNG seed is derived from the first 15 hexadecimal digits of SHA256 over the domain-separated canonical sphere seed string. It is not a planetary coordinate or resource quantity, and the native receipt also retains the exact signed sphere seed, generator/environment revisions and hashes.

## Bounded trusted source selection

Selection revision 1 uses the real generated atlas, flora revision 0 and day 0. It scans at most 448 coarse atlas entries between latitude rows 120 and 375, with a deterministic rotated longitude scan derived from the native RNG seed. Only an actual dry forest anchor (existing biome codes 1–3) is eligible. The 30 km geodesic offset is part of the revision. Up to 16 eligible candidates are sampled. Each such candidate contains exactly nine adjacent 32×32 chunks, 9,216 native cell centres at 100 metres spacing in a 9.6 × 9.6 km region. The centre chunk must be Forest. Each complete chunk must resolve solely to the native Forest or Plains class. All water, unsupported biomes, and mixed native classes reject that candidate; a bounded exhausted search reports failure rather than substituting terrain.

The worker never calls native state or the UI. Cancellation flags are protected by a mutex. The existing planet generator's finite internal attempt loop is not preemptible, so cancellation finishes that part before discarding the result; subsequent sampling checks the flag between rows. The main thread installs no candidate until all sampled centres, bounded receipt validation, and native source/frame identity agree.

This is class-level native terrain with a bounded visual-only 200 m relief mesh derived from the same verified sphere (see [mapped relief](MAPPED_GEOGRAPHIC_RELIEF.md)), not an exact surveyed slope/elevation, polygon boundary, subcell water-crossing, weather, animal, metal-deposit or vegetation-stock contract. Broad native Forest/Plains capacities are native simulation units, not OriginFall kilogram or biological resource measurements. Only actual mapped chunks may be queried or navigated. The nearby regional map has an unknown border without invented terrain. The planet's full spherical surface and native planar theoretical address space remain distinct; no full-planet authority or alignment is claimed.

## Saves and restoration

The generated mode uses `user://native_geographic_seeded_v1/seed_<canonical signed seed>/`, with an immutable `geography_v1.json` source identity and the native checkpoint under `native/`. The sidecar includes mode, selection revision, seed, native seed, source digest, atlas and environment hashes, revisions, anchor, radius and sample count. It contains no simulated resource or calendar state. Existing native two-generation checkpoint replacement owns persistence of all gameplay state including the exact accepted source receipt. Neither the fixed mapped mode nor ordinary native mode is allowed to share the generated mode's default directory.

Load enters the saved signed seed, regenerates the real sphere and exact selection, compares canonical sidecar bytes and the native checkpoint's immutable digest, and binds a fresh runtime key. Altered metadata, missing/unsupported source or mismatched native receipt refuses installation. The already open native world remains paused and intact. Pending native day work remains pending across save/restore; no elapsed time is skipped.

## Validation

Use an exact matching OriginAI native library containing local-terrain schema 1; the old-ABI build keeps ordinary native mode available and disables both geographic experiment buttons.

```sh
sh native/canonical/build.sh /path/to/matching/OriginAI
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . -s character_qa/verify_native_generated_geographic_preview.gd
```

This genuine host test generates distinct positive and negative actual sphere seeds and validates the deterministic source, wet and mixed exclusions, native snapshots, 100 m geometry, bounded map, cancellation, source corruption rejection and checkpoint replay. The test performs multiple actual atlas generations and may need several minutes on constrained hosts. Host-only timings and RSS are not Android physical-device performance evidence.

Verified host run against OriginAI source commit `233b8c8a4656d4804f712eb3b39bb2e0b9f48ede` (Linux native release library SHA256 `48768a237408334a8ecfe4e2ddc942773989b15c77c6ba58916a54af7df64b76`): 9,357 checks passed, zero failures. Source digests were reproducible:

- Sphere seed `42891`: `8d3d80e8672477444fe194bed26a236bfee59fea4589ac1e47b364cea4b73691`, anchor picoradians `[-544477520177, -493190731645]`.
- Sphere seed `-72931`: `b738ede659463c775a85ca998b25db8b9a2e9ec6cc79b14ca23ca611edc25b52`, anchor picoradians `[-544477520177, -1479650824872]`.

Measured host source generations 11.1–12.2 seconds in that run (multiple actual regeneration and rejection tests); full QA 74.48 seconds, child peak RSS 282844 KiB. These timings are intentionally not a low-end Android runtime or FPS claim.
