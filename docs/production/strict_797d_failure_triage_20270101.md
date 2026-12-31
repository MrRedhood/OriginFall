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

### 05:12 IST — all seven old diagnostic suites now actual clean on current source

Independent fresh public exact checkout `6a03e6393b5f171b467bf3a06f2789a7161da67e` (same runtime8cd7d3b), Godot4.8, actual SHA-verified 28 icon atlases. Panel Git blob `ee7b85e82b69c417f3b53fc231d36a1da75d7795`, SHA-256 `81bfe618f337c8b28a2857b532e0e4a1997e1a604f84b873f4ad3bdbe4035714`. V1-policy all seven suites **2,394/2,394**, every exit0, no SCRIPT ERROR or leading ERROR. Exact logs:
- household99 `53d843f221eaf8a0cfa41401d638c5434cf58d66c5b1240468a27be5e16b4c7c`
- orchard84 `fd2522a0cce4658f86df16ddf68dc42f5ebf025e1f108db99ca676a6e56c0a64`
- PFD167 `9e1970a4f6fea5be5cde27c60ad0d942567385cba0fd07b901cedbc0343c8c32`
- rev11 364 `19bcb800aa17af8b17e1a24ae33ce10b2745e68936bceae096b41aa11807f697`
- rev12 308 `79875b3dc060cd3cb2ac2a48e3e266aa2aaeae623a7400941cccd7379a564c7a`
- early100 `69bf9e58c7362ee8f9af356a2f432fe78ebd3aa2bae696e1b8ea753a21e30060`
- exact icon1272 `46bfae72e03874a4b1c29483a7eda1585d8723015e906fd09fc9512f98e5d521`

No runtime edits during this retest, seven prior diagnostic failures are verified repaired. Developer-policy reruns and independent exact historical predecessor fixture correction underway.
