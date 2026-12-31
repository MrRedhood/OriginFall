# Build-card access and owner-truth polish — 2027-01-01

Target: Android-oriented independent V2 build browser. Local Godot 4.8.0 headless host checks against the imported developer asset stage; source tree feaa421 (publication-equivalent b00700e). This is presentation-only: **no definition, receipt, research, stock, simulation, rendering asset, or archive modifications**.

## Reproduced defects and correction

The exact historical exterior definitions recently admitted as actual scoped gameplay have immutable legacy notes and raw capacity. The build catalog had not yet switched these details to the live authority: Small Farmhouse (BLD-000046) lacked its 5 actual bed capacity and displayed “No production or service effects”; Salted-Food Store (BLD-000028) and four other accepted auxiliary stores likewise appended the contradictory historical note. The card also placed the research/era lock explanation after the material list. Actual completed/eligible effects now use the existing V2-only exact owner predicates and effective capacity. The old raw rows are not rewritten. All auxiliary stores show their actual finite custody and exact limitations, not invented refrigeration/drying/processing. The farmhouse states 5 residents and no automatic farming or heating. Their authored artwork, original footprint, bills, labor and research remain unchanged.

Short screens under 400 physical panel-height pixels now show the exact selected image in its thumbnail strip but omit the redundant large detail-pane image. Wide screens retain both. The reference and lock statuses precede costs. The reference-only Ice House (BLD-000029) remains view-only; it has neither new salting nor ice storage authority. Default menu still excludes reference-only and locked plans; “All plans” allows inspection only.

## Verification

A focused regression against the unmodified source failed **6/64** assertions (three actual defects at each of 640×320 and 1600×720). The fixed test passes **66/66** on the imported developer stage. All 3 exact selected IDs retain matching atlas region/resource path. Real input events toggle All plans/category, click cards and close. Exact physical screen rectangles:

| Resolution | Before detail pane | After detail pane | Preview button |
|---|---:|---:|---:|
| 640×320 | 128 × 86.0 px | 128 × 156.8 px | 128 × 48.0 px |
| 1600×720 | 288.072 × 371.7 px | 288.072 × 371.7 px | 288.072 × 48.6 px |

Short detail pane gains 70.8 physical pixels (+82.3%), with in-bounds frame, category and close buttons ≥48 physical pixels, no new artwork. The wide layout is unchanged. Exact housing quote still 78 crew-hours and real original materials; the stored goods remain only three proven types and finite 250-unit capacity. Locked/reference previews cannot place; stock/construction snapshot dictionaries compare exactly before/after browsing. The test uses an explicit Stone/Bronze eligible context against real owner APIs, not a claim of reaching those eras through normal play. No physical Android device result is claimed.

Run: `godot --headless --path world_generation -s game/tests/verify_build_card_truth.gd` against an imported project asset stage. Marker `BUILD_CARD_TRUTH_QA checks=66 failures=0`.
