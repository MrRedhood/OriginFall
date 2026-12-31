# Strict independent failure triage — 797d4ea

[Actual complete-independent run 53046048204](https://github.com/MrRedhood/OriginFall/actions/runs/53046048204), source `797d4ea56504e46221f503dc1b213e2247e33f2b`, job 164256832664. Downloaded actual report artifact 18367321750, ZIP SHA-256 `c1271a55bcf600cd17faca4a582738643fd7b98839450cd7b530f3af8195bebb`; summary contains **416 pass, 8 fail, 424 selected**, no missing/unclassified scripts. Actual strict test phase 3,635.872 seconds, Godot4.8 checksum pinned, single worker. This older run is failed, not green.

Seven suites had successful logical assertions (exit0) but strict diagnostic failure, all at `OriginFallRecipeBookPanel._sync_resource_links` comparing String and Dictionary in metadata at line487:

- `verify_city_orchard_textile_visual_links`
- `verify_city_household_stock_visual_links`
- `verify_city_rev12_stock_visual_links`
- `verify_city_rev11_stock_visual_links`
- `verify_city_pfd_visual_links`
- `verify_exact_stock_icon_expansion` (1,272 logical checks)
- `verify_early_stock_profiles` (100 logical checks)

Root already corrected type-safe metadata comparison in f33aa543, preserved in current 8cd7d3b. Five old regressions were verified on actual compact V1 and prior f33 V1 full build with no diagnostic. Two remaining strict suites are being independently verified again; the latest full run is executing. Do not suppress the strict error gate.

The eighth failed suite `verify_segmented_raw_receiver_session` exits1 with 48 checks, two failures: "Exact append-only receiver predecessor" and "Old exact developer prefix cannot contain new alias". This is a stale chronology assertion after later real paid aliases appended. Current test still assumes Segmented.ID is the last record, then pop_back removes an unrelated later alias; the subsequent forged historical fingerprint is not the intended pre-Segmented prefix. Fix precisely selecting and validating the historical boundary and prefix fingerprint, preserving the atomic incompatible-save rejection and all other runtime tests. Test-only patch is under verification as of 05:10 IST, not yet merged. No evidence of a broken actual raw-receiver paid flow in this log (other 46 logical assertions pass). Latest complete-independent 53053401714 is already running; no prior full green claim.
