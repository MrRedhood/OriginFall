# Needs thermal clothing projection — 2026-12-31

The read-only Needs card previously constructed a full sorted living roster, including unrelated family relationships, before selecting living adults and counting owned garments. It now scans the same authoritative state and birth-day fields without sorting or projecting relationships, retains only living adult identity strings (maximum 256 on valid state), and counts active clothing from the existing owner. Eligibility is exactly the old `day - birth_day >= 18*365` condition, and the resulting view shape and values are unchanged. No persistent cache or new save field; same-day changes remain visible. The separate preventive wash candidate already uses raw owner state and does not construct relationship projections, so this patch does not alter it.

`verify_thermal_needs_projection` checks actual UI labels, buttons, 48px controls, exact complete result dictionary, and SHA-256 of all three unmodified survival/production/construction snapshots. It also checks same-day death, exact birthday boundary, policy toggle, stock change and expiry. All 85 checks passed.

Host-only synthetic projection measurement, 120 alternating before/after calls per workload, Godot 4.8 headless. Archive and equipment records in this benchmark are explicitly synthetic projection fixtures, never advanced or restored as an actual simulation save. Genuine paid garment behavior and actual save/replay remain covered by the existing clothing integration suites.

| Alive / lifetime | Before median µs | After median µs | Before p95 µs | After p95 µs |
|---|---:|---:|---:|---:|
| 30 / 30 | 382 | 53 | 4,398 | 427 |
| 256 / 256 | 9,571 | 902 | 55,378 | 7,725 |
| 256 / 4,096 | 17,124 | 6,207 | 59,020 | 19,458 |
| 30 / 4,096 | 6,179 | 3,902 | 9,622 | 5,228 |

The old intermediate full roster serialized to 11,035 bytes at 30 living and 100,536 bytes at 256. The published summary is exactly equal (172–178 bytes for these fixtures). Those are JSON sizes, not measured allocation savings. The new path eliminates constructing the intermediate rows but still scans bounded lifetime state (4,096 maximum valid identities). Timing was measured on a concurrent host workload; it is not physical Android FPS, frame time, PSS, or RAM certification.
