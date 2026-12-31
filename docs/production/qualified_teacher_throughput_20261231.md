# Qualified teacher throughput — 2026-12-31

OriginFall independent city-builder gains an education-driven productivity loop without introducing another education clock, duplicate teacher ledger, or unearned credentials. A willing adult with an actual prior graduation in the campus's applicable tier can serve up to 20% more learners in a named career day. The increase is rounded down and bounded by the existing physical classroom capacity. Thus the canonical Schoolhouse (20 physical seats) can teach 14 instead of 12; a starter teaching hearth physically limited to eight remains eight. The effect is zero on legacy anonymous days, and students still receive exactly one attendance day per actual attendance.

Education scheduling no longer treats adults waiting for a missing, locked, or inoperative later-tier campus as unavailable mentors. Existing adult work authorization, school research and era gates, independent career willingness, specialist practical-mentor requirements, ordered stage progression, age 6–30 study rules, and education/research-point clocks are unchanged. The feature does not grant money, directly modify production output, or accelerate the number of years needed for a graduate.

Staffing & schools and selected-resident education views distinguish normal seat capacity from the maximum with qualified teachers. These are potential places, not guaranteed attendance. Save structure is unchanged; restored above-baseline attendance must be matched to the independently restored actual named teacher shift and an earlier same-tier graduation (and the same physical school identity).

## Evidence

Godot 4.8, exact main source-only isolated QA staging, no Android FPS claims:
- `CITY_CITIZEN_EDUCATION_QA checks=5951 failures=0`: canonical Schoolhouse and hearth metadata; 730+1460 actual study days with one adult transition interruption, graduation day 2191; anonymous day 2192 remains 12 pupils; next named day serves 14, each one attendance day; withholding graduate next day returns to 12; exact receipt and save cross-owner checks; missing receipt, missing authority, and same-day graduation corruption rejected. This multi-year test uses fixture construction/registry state and real education, career and production owners; existing tests separately build a genuine starter school and verify attendance only after completion.
- `CITY_STAFFING_REPORT_QA checks=52 failures=0`.
- `CITY_SELECTED_CITIZEN_PROFILE_QA checks=34 failures=0`.
- HUD script parser check passed.

No source/archive files deleted, no new 3D models, no changes to OriginAI.
