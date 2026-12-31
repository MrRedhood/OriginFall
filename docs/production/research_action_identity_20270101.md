# Research UI action identity correction

Exact audited local source c56530f60bfa04d2fa0f0f4f1b4c6937ef3e3cfd/tree af660c75bd2a8f16bf7fa700bcfab3f653087adb (same runtime as current research-clock publication). Baseline HUD SHA 8183265b2080bf7c13d55b1dda259d1394b168d1d8b6671b08da07adae5ffb51; baseline independent session SHA 55ff85f1b7359bd4ebceebd67ac75b8b8e59c26bf494701f293897ee7dd480d3; both exact immutable bytes.

## Actual defect and reproduction

At real compact 640×320 with 30 real founders, completed day1, explicitly restored valid historical earned-balance QA fixture 24 RP (no opening-game grant introduced), select actual ready Novice Medicine. Physical mouse/touch-equivalent DOWN on Spend points, independently execute legitimate exact purchase of Novice Medicine, refresh current Ready filter while touch is held. The baseline silently selects Cloth Currency because first selected family disappears. UP spends an additional point on Cloth Currency even though the original touch addressed Novice Medicine.

Baseline actual marker:
`RESEARCH_RETARGET_REPRO before=medicine_novice after=currency_cloth dispatches=["currency_cloth"] spent_before=1 spent_after=2 reproduced=true`.

## Correction

- Explicit open, search, page/filter, or row navigation may select another available family. Periodic refresh never silently arms another row when deliberate selection disappears.
- A press captures the exact current research owner, family, action kind, and prerequisite target. Release re-queries real authority and validates every identity, ready/visibility state and current target. Stale / unarmed signals fail closed; cancelled hold and hidden dialog expire tickets. A fresh deliberate selected family remains usable.
- A transient read-only `research_view.owner_key` is the actual research object's instance ID, so full owner replacement during save/load invalidates held actions without altering any save snapshot, research rate, purchase price, technology, ledger or stock.
- Search edits immediately disarm old actions before polling.
- Clock/progress, existing 48px targets and prerequisite navigation remain unchanged.

## Verified tests

Actual clean focused `RESEARCH_ACTION_IDENTITY_QA checks=27 failures=0 exact_initial=medicine_novice valid_new=currency_cloth spends=2 dispatched=["currency_cloth"]`. The final spends=2 consists of the legitimate first external purchase and a later new intentional user tap only; stale original UP and synthetic stale pressed signal left spent=1. Real full snapshot owner replacement between DOWN/UP rejects both unlock and prerequisite, fresh exact prerequisite navigates without spending, search change disarms, final deliberate currency tap works.

Adjacent clean `RESEARCH_CLOCK_UI_QA checks=387 failures=0` (actual 640×320 and 1600×720, actual paid school), `CITY_CALENDAR_RESEARCH_QA checks=654 failures=0`. Total final 1,068 checks, zero failure/error diagnostics. No APK/device performance claim; host UI test.

Patch only HUD and ephemeral session view metadata plus one focused test. No remote writes.

## Root independent rerun (04:21 IST)
All three focused suites ran in both actual developer-profile and compact V1 staged contexts: **2,136/2,136** (27 + 387 + 654 per tier), zero diagnostic errors. Both use the exact patched HUD and session source. The V1 sparse fixture/source preflight passed 22 fixtures and 13 exact pins; the new test is registered in the complete independent suite and V1 verification.

Root diagnostic log SHA-256:
- 776a8c7c45e9c29e71823216fe0893b6c0b0a8a8b5ef84da68c91a84c9e6cef3  dev/verify_city_calendar_research.log
- 7411878f743a599259a27b9a7ed5c28ddb03b0a915d80a6ab130a4b96341105f  dev/verify_research_action_identity.log
- d19caa84bd94ff317fd5022f3d7237747d38a7ee41f0e7671b2481d85c844340  dev/verify_research_clock_ui.log
- 776a8c7c45e9c29e71823216fe0893b6c0b0a8a8b5ef84da68c91a84c9e6cef3  v1/verify_city_calendar_research.log
- 7411878f743a599259a27b9a7ed5c28ddb03b0a915d80a6ab130a4b96341105f  v1/verify_research_action_identity.log
- d19caa84bd94ff317fd5022f3d7237747d38a7ee41f0e7671b2481d85c844340  v1/verify_research_clock_ui.log

Fully imported developer virtual-world entry regression also passed **258/258**, including actual market/camp, research filter and locked-card deep-link, saved state, citizen/map UI, 2,373 plans, 93 families and full 1,500km map with 12km active coarse window. Log SHA-256 `a6974180f7fe53c4ac9eb5993cf7fb1ee798ece73660ca204039970c5627fd3b`, zero error diagnostics. Earlier attempted virtual-scene execution in a deliberately minimal test stage lacked imported PNG/SVG scene resources; the correct full stage run supersedes that invalid attempt.
