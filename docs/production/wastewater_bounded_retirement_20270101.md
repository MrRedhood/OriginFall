# Wastewater history-cap retirement correction — 2027-01-01

The previous bounded wastewater owner stopped entirely at 2,048 dense daily records. If retained wastewater remained, the owner stayed paused indefinitely and could not complete retirement. This correction preserves all original paid dense history, automatically closes intake on reaching the cap, and continues the normal city calendar until the existing finite retained mass drains.

The post-cap ledger stores only positive-progress drain records. Every one of those records must reduce the retained mass by at least one unit, so at most 52 records (the sum of lift, raw-yard and treated-buffer capacities) can ever be added. Blocked days settle the calendar without adding history rows or receiving new wastewater; when a route becomes ready again, normal retained-mass processing resumes. The current display reports zero outflow on a blocked day rather than repeating an older progress record.

Below-cap schema-1 snapshots retain the original exact shape. At the cap, the same schema carries explicit sparse progress and legacy inactivity fields. An old exhausted snapshot with the exact prior dense-only shape migrates by closing intake at the historic cap and retaining the existing mass and paid records; elapsed previously paused days are not retroactively processed. Other stale active snapshots remain invalid.

Restoration reconstructs each dense row and sparse positive-progress row using the existing conservation equations and exact paid site-wash witnesses. Each historical ready row additionally rechecks both pipe-leg terrain surveys using the recorded deterministic date. This verifies terrain and ledger replay, not complete independent proof of every historical structural condition or repair state. Sparse gaps never create wastewater, goods, money, or other production receipts. Current settled active gaps are also checked against current route readiness.

Retirement releases the wastewater-specific active-route restriction, but existing construction rules do not authorize demolition of these civic/exterior endpoints yet. The route summary and asset cards explicitly distinguish retirement from demolition. No source assets or construction demolition rules are altered.

## Local evidence (Godot 4.8)

- `CITY_SEWER_NETWORK_QA checks=135 failures=0`. Short test-only cap reaches day 9 after four genuine paid wash rows. An actual lift repair remains unstaffed for 96 completed city days; all 24 retained units and four original rows remain unchanged, with zero sparse rows. Repair then permits drainage of exactly 24 units in six positive sparse rows. Inventory conserves. JSON-normalized cap, blocked, migrated and retired archives restore exactly; malicious outflow, invalid day, fabricated no-progress rows, and unsuitable historical dense/sparse terrain fail restore.
- `CITY_SEWER_CONNECTED_SESSION_QA checks=53 failures=0 day=92 captured=40 predrain_outflow=16 pipe_units=13`. Ordinary connected below-cap workflow, named paid washes, full session save and manual retire all remain valid.
- Worst-case representative terrain-replay benchmark: 2,048 days × two near-maximum 250 m legs, 4,096 deterministic leg surveys, 3.722 seconds on the host. This is not Android device performance certification.

No drinking-water or sludge stock is created; no real-world engineering, public-health effect or environmental certification is claimed.
