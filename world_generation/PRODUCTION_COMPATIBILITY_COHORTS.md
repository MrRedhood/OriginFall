# Additive production catalog compatibility

The world save contract remains unchanged. The external save still carries its exact historical catalog SHA-256; old recipes and stock IDs must be present in that release. The internal, bundled compatibility manifest now uses schema 2, `verified_additive_cohorts`; this is not a player-editable save format and does not change production schema 1.

All eight exact published catalog fixtures (364, 457, 461, 464, 476, 484, 490, 500 recipes) are independently byte-pinned in `tests/build_compatibility_manifest.gd`. The builder normalizes the same eleven operational recipe fields as the previous compatibility scheme, verifies every earlier key's semantics before accepting an additive descendant, and refuses changed/removed historical resources, recipes, workstation descriptions/source provenance, technology names or shared contract. A non-additive migration requires a deliberate separately designed migration; it cannot be represented as an additive cohort. The exact 500 source fixture is newly pinned for future catalogs.

Each group (recipes, resources, workstations, workstation sources, technologies) records a sorted list of its newly introduced IDs and a SHA-256 of the canonical sorted mapping for that cohort. Each release records its original save digest and the cumulative exact counts in every group. The runtime reads only the bundled, exact-byte-fingerprinted manifest. It checks every cohort once against the actual current definitions, then exposes historical membership as an introduction-rank comparison. One changed cohort rejects that exact release and all later dependent prefixes, preserving valid earlier prefixes. The engine never reconstructs missing recipe/stock semantics, never treats an unknown digest as accepted, and never accepts a later stock/recipe ID under an earlier digest. Historical metadata is not duplicated across releases.

Runtime limits are explicit: 64 ordered ancestors, 1 MiB of UTF-8 manifest data, up to 32,768 unique IDs in each of five groups, identifiers up to 160 characters, sorted nonduplicated cohort keys, distinct exact digest records, and cumulative counts independently rechecked. Oversized, malformed or structurally inconsistent records reject all historical admissions before installing a partial view. Existing production owns state, transactions, pending steps and restore validation separately; this change only governs the immutable catalog boundary.

## Adding future releases safely

1. Preserve the complete previous production catalog at the next exact fixture path and its SHA-256.
2. Append its path/count/digest to the ordered builder list. Do not silently remove old entries.
3. Add actual catalog entries and recompute the dependency report; preserve existing definitions and station/technology semantics.
4. Generate the compact manifest with the developer test script, update the exact pinned manifest hash in `production_catalog.gd`, run additive save/replay and cohort tests. Future releases beyond the bounded limits require intentional audited changes, not silently discarded history.

## Verification

- Original seven-ancestor manifest: 435,142 bytes. New eight-exact-ancestor manifest: 63,886 bytes (85.3% smaller) including current 500 fixture.
- A generated **size-only test**, not game content, extended the eight real fixtures to 64 hypothetical additive releases with 560 new recipe and stock IDs; manifest 117,877 bytes. It validates all cohorts. A separate size-only 11,300-resource candidate produces a 264,976-byte manifest, below the 1 MiB limit (the actual game remains at 2,370 resource definitions). Cap/rejection tests try an invalid 65th release, oversized input, malformed IDs, forged counts, unknown groups and duplicate digests.
- Actual current and historical membership tested for every 500 valid recipe and 2,370 resource IDs at all eight exact releases. The real 500 partial production job restores into a test-only additive future fixture, deterministic across budget choices, and rejects falsely claiming new stock under the 500 digest.
- Existing historical additive replay and 500-recipe transaction tests remain mandatory. The new cohort gate is also registered in coding and independent test runners.
- Host timing is not an Android measurement; startup and simulated 64-release timings depend on concurrent host load. No physical-device performance claim.

### 2027-01-02 test-build sprint, first additive food release
The exact 855-recipe catalog is preserved at `tests/fixtures/production_catalog_855.json` (SHA256 b3894b159ebed372bee43085cc2d2f6202345199c6b165acd5a76c127794dc0f). Added eight stock IDs and nine conserved game recipes without changing prior immutable entries. Generated 25-cohort manifest SHA256 eb2e3a5c4b6c9f2b5500405dca74f287d2f9d104d4e678def411f16aac6cd3fe; 86,458 membership/negative/size checks passed. Exact prior digest membership and pending production replay remain authoritative. This is additive catalog compatibility, not a new save schema.
