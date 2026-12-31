# OriginFall evening verification checkpoint — 31 December 2026, 22:25 IST

The requested timeboxed city-builder sprint (21:40–22:30 IST) implemented twelve original, compatible adaptations of the three supplied audit families while preserving OriginFall's game rules. Runtime candidate: `407c6f517c0e8b089e1b7c6e8a0ccf9a51e670b1` (exact tree `40c531965c91d21fb341bc7a1aaf444093cbf372`). The main head `64be59955d2ce59704a6a08ad4e5a6a255e041bf` is a documentation-only descendant. See [complete implementation ledger](city_builder_adaptation_evening_20261231.md), [continuity](continuity_and_acceptance.md), [Antigravity tasks](../../Antigravity.md) and [handover](../../Antigravity-handover.md). No source/archived artwork files were changed or deleted; no new branch, force update or release was created.

## Current actual CI

| Candidate | Job | Latest observed status, 22:25 |
| --- | --- | --- |
| 407c6f5 | [Coding](https://github.com/MrRedhood/OriginFall/actions/runs/53000981735) | Passed, reports artifact 18345273685 |
| 407c6f5 | [Strict complete-independent](https://github.com/MrRedhood/OriginFall/actions/runs/53000981735) | Pending behind previous serialized full regression; 389 suites registered |
| 407c6f5 | [Host integration](https://github.com/MrRedhood/OriginFall/actions/runs/53000981831) | Passed, reports artifact 18344893524 |
| 407c6f5 | [V1 Android core](https://github.com/MrRedhood/OriginFall/actions/runs/53000981783) | Running actual V1 gameplay contract step |
| 407c6f5 | [Integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/53000981733) | Build passed; API24 x86_64, API30 translated ARMv7, API35 translated ARM64 runtime lanes running; build reports 18345900895 |
| 465aa74 | [First-batch host](https://github.com/MrRedhood/OriginFall/actions/runs/52999210433) | Passed |
| 465aa74 | [First-batch integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/52999210399) | Build plus all three runtime lanes passed |
| 465aa74 | [First-batch strict](https://github.com/MrRedhood/OriginFall/actions/runs/52999210381) | Running; its fast job and previous V1 build were superseded by final new code |
| 1a6321f7 | [Previous established baseline](https://github.com/MrRedhood/OriginFall/actions/runs/52966921439) | 382/382 strict independent suites passed, all four workflows green |

Integrated debug APK artifacts exist in the latest CI (ARM64 18346046113, ARMv7 18345896647, x86_64 18344364748). Do not call these signed production releases, full V1 acceptance, or physical-phone validation. GitHub Actions continues independently after Dot's deadline; no additional monitoring or automatic resume requested.

## Verified local headless V1 soak: actual gameplay and real controls

Godot 4.8, independently staged/imported V1 assets, 30 living starting residents, finite test-only supplied shelters/rations, 12 km active window. Actual existing benchmark harness **72/72 passed**, 3 samples of 15 seconds each and at least 48px physical-equivalent compact controls.

| Selected speed | Process p95 ms | Process p99 ms | Actual game days advanced | Peak Godot engine static allocation bytes | Peak active geometry triangles | Loaded stream chunks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1× | 25.918 | 45.082 | 2 | 321,868,905 | 251,939 | 61 |
| 8× | 28.787 | 189.359 | 18 | 338,141,301 | 255,481 | 61 |
| 120× | 27.331 | 37.615 | 33 | 338,339,443 | 255,025 | 61 |

These are **host process intervals and engine allocation counters** only; display FPS, GPU draw calls, VRAM and physical Android PSS/thermal are unknown in headless mode. The selected accelerated speed is not proof the simulation sustained the literal multiplier (especially 120×). Imported V1 textures: all 464 actual ETC2/mip resources passed, 90,369,416 compressed bytes vs 652,766,472 theoretical full RGBA8 equivalent with mips, 0 above-class-cap. 179 V1 asset packs / 229,090,380 raw GLB bytes. Scope is bounded stage and theoretical texture memory, not actual phone memory.

Other actual integrated local evidence: legacy save 1,833/1,833; livestock 603/603 (600 days; 12 births, 197 milk, 505 eggs, 14 wool); education 5,980/5,980; career 942/942; construction 601/601; HUD 751/751; menu 327/327; named work 87/87; named work priority 70/70; redevelopment 696/696; planning probe 18/18; citizen follow 34/34; cohort 26/26 and staffing UI 57/57; thermal needs projection 85/85; compiler explicit report 13,628/13,628; asset connection audit 5,284/5,284. These are selected suite counters not a summed, duplicate-free CI assertion total.

## Remaining blockers and next handoff

- 4,275 indexed identities classified, not all gameplay functional: 828 playable construction plans vs 1,536 reference-only (classification does not guarantee every material source); 47 playable plans still have 81 material-pair gaps (glass38, structural steel32, rebar6, cast bronze3, aluminum2). 753/97 recipe classifications, 860/1722 resource routes, 87/6 research families, 31/9 technology tokens, 623 abstract source witnesses.
- Full organic research scale, advanced electricity, water/sewage networks, zoning, large traffic/transport dispatch, expanded disasters/disease, full acquisition chains and 3 GB physical Android long-session performance remain unfinished. The independent 71-task Antigravity queue explicitly tracks safe modules and audit/asset tasks without overlapping the live owners.
- Preserve 1500×1500 km world, 12 km active window, 30 founders, biological growth, education age eligibility and real resource/labor construction. OriginCoin stays earned via actual trade and used only for trading. No taxes, first-person game, unrequested archive deletion, or fake functionality.


## 22:28 IST additional CI result
The **latest candidate integrated Android run 53000981733 passed all jobs**: native build plus API24 x86_64, API30 translated ARMv7 and API35 translated ARM64 emulator runtime. Latest host integration 53000981831 and coding job 53000981735 passed. V1 Android 53000981783 was still running its actual gameplay contracts; latest strict independent remained queued behind first-batch strict, still running. This is actual emulator/CI evidence, not a physical 3 GB phone result. No observed new failed job; earlier cancellations were superseded work. Further GitHub jobs may proceed independently, with Dot work stopped at the agreed deadline.
