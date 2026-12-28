# Independent world: unchanged wildlife presentation reuse

The independent generated planet remains authoritative for animal ecology, plant ecology, stocks and calendar. This change never advances them, changes habitat, removes animals, alters animations or introduces another simulation owner. It improves the rendering-side CPU work only.

The existing animal host continues to advance each actual observed interpolation track each frame, determine near/far tier, and handle close inspection and model loading. It keeps one small receipt for a successfully presented visible animal (maximum 24), keyed by the publication revision, exact position, exact bearing, requested detail, pause and motion flags, and the actual presenter wrapper token. The presenter confirms the still-owned normal model and recomputes its existing near allocation rule before reuse. Exact unchanged inputs skip the repeated species/action/water-pose resolution and duplicate transform writes. Godot's existing AnimationPlayer continues its authored playback; legitimate movement, changed action or publication, new/removed model, tier promotion/demotion, failure/retry, or active extra-detail inspection must use the original full path. Receipts are reset or removed with existing actor ownership. No caches, model bytes, animation state, or presentation receipts are saved. No new assets, shaders or native code.

## Real fixture evidence

Reference independent world 20261227, day 0, 25 chunks, 1,408 rendered natural instances in 175 groups, 8 actual presented wildlife actors. Host Godot 4.8 Compatibility OpenGL ES 3.2 (Mesa llvmpipe software renderer); 1280×720 window. Performance and Detail modes use their existing settings. The following is **presentation resolver CPU stage only**, not a GPU/physical phone FPS claim. Existing scene instrumentation was applied in an isolated profile project, not included in production runtime.

| Quality | Camera (m) | Draw calls before/after | Visible triangles before/after | Resolver p50 before→after (µs, actual GLES) |
|---|---:|---:|---:|---:|
| Performance | 35 | 47 | 16,752 | 1,178 → 194 |
| Performance | 260 | 244 | 85,858 | 634 → 181 |
| Performance | 550 | 355 | 121,248 | 559 → 179 |
| Detail | 35 | 47 | 32,286 | 703 → 207 |
| Detail | 260 | 244 | 110,146 | 557 → 197 |
| Detail | 550 | 355 | 145,412 | 605 → 200 |

The old actual GLES run used 60 samples and optimized run 20 samples per camera; host wall time and p95 varied substantially under concurrent work, therefore do not use them as an overall FPS comparison. The initial graphical old-run state-print helper called a nonexistent plant hash method, a QA-harness mistake only; GPU counters/screenshots were actual. Corrected headless old/new measurements verify exact identical ecology/plant/atlas hashes at every quality/zoom; optimized actual GLES verified those hashes as well. The actual scene pose parity test checks exact wrapper token, transforms, clip/state, bone poses and playback clock against forced full resolution. Separate screen captures had 98.91–99.75% identical RGB pixels, with mean absolute differences 0.016–0.041/255 because visual wind/other frame rendering timing is not frozen across independent captures. No intentional pixel/geometry/LOD reduction.

Headless full-scene per-frame resolver median over the six camera/quality combinations fell from 452–910 µs to 176–201 µs. A paired same-process benchmark of 200 alternating exact paused observed-input cached/full calls measured median 48/167 µs (71% lower), p95 92/1,605 µs (host scheduling noise affects tails; forced full includes writing a new receipt). This optimizes unchanged wildlife state, not all running gameplay: moving/interpolating or newly published actors still take the full path as needed. Actual graphics workloads remain bounded by the same stream/LOD rules. Initial rendering stream reached all 25 chunks; actual touch-pan stream assertions still pass. Physical Android RAM, thermal behavior, sustained FPS, and ARM hardware are unverified.

Actual same scene starting ecology `e46378baa0839d9244cd923adb47e897837d0ff97fa307fd9ab27c8abc39d190`; plants `7088f0b98cdf690395d464acf9f5ed037bce60ae4dba53f9c3021e314088c230`; production `3badc82147a6e47a59d482e596b0c668c618459c0493abc544b97c7cf081a6aa`; atlas `a495de1cb6a71aa1693f0d309c26b17a6f2e4472134b00a0d354c43fc5097a39`.

Dedicated actual-world test `character_qa/verify_independent_visual_reuse.gd` passed 29/29 incl 120 unchanged paused frames (all 960 actual actor applications replaced with reuse), exact cached/full visual parity, running authored animation clock, actual owner ticks and movement, invalid replaced wrapper, quality and cache limits. Existing regressions passed 85 animal interpolation/animation, 34 live clock, 28 actual wildlife inspection, 57 close import/runtime, 4,905 live vegetation LOD, 6,061 chunk stream/touch pan and 32 independent save/harvest/construction assertions (11,231 total). No OriginAI files or authority changed.
