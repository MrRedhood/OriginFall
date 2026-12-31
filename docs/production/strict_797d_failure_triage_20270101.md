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

### 05:14 IST — verified complete focused correction

Developer-policy identical seven guide suites also passed **2,394/2,394**, byte-identical logs and zero diagnostics. Total fourteen real Godot policy runs **4,788/4,788**, no game changes.

The narrow receiver fixture fix is now verified. Independently loaded original historical published source 14a66c241c41a2553bbdde1f88630f6184b3359e (2,369 definitions) and current runtime8cd7d3b (2,373): receiver BLD-930009 at exact index2,368, previous BLD-930008; reconstructed immutable historical predecessor fingerprint `f5409a6129b862bd2cdc56564772b73799ce9593f76213ae647e4c93ea640e0a`, same current prefix, exact admitted2,368 identities exclude the receiver. Historical full catalog SHA `a4c8bef436f41f81da63196a92774de1097820de1fd3880b50911167657b08ad`. New fixture keeps atomic forged historical-save rejection and tests real paid raw water transfer/withdrawal. Actual imported Godot4.8 source session **SEGMENTED_RAW_RECEIVER_SESSION_QA checks=49 failures=0 day=193 residents=30**, hash `b86d7d095d680c01d3fcfbda9040d8d788e4cde17b05dc9b6ca5a906bcb0a4a3`. All eight prior failures now independently addressed in focused current-source tests. Exact verified file blob `0cfd13c4a1b6932f193e0223b7f7e7b8e87f767b`, SHA256 `7242641df3f7655d6afa9b0828437dac917b3508693efe673956b8cb053972b7`, patch `b7f4b30ca67e684e77a061ff11d62d7f0528c7c625f262cf93e27a1f91351b01`. One GDScript test +11/−3 only, no gameplay, catalog, save, source asset or archive edit. Adjacent eight paid alias tests audited, no additional stale tail assumption found. Latest already-running strict8cd includes old fixture; a new complete independent run is necessary for corrected test tree. Do not claim full suite green based on focused checks.
