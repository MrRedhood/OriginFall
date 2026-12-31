# OriginFall canonical research balance verification — 2027-01-01

Source: local immutable 3b2aa53ec8281711ef655ec92094eca4f7f50ea4 / tree 42c535d7dffcc7208574fb095def4fbf5fae3d45. Exact current research/calendar/education/session/construction/playability sources and actual data/test scripts were verified byte-for-byte against this tree; no gameplay source edited.

## User-specified rates

- One civil month at 1× is exactly 180 seconds, with daily costs distributed across each calendar month's actual number of days. Simulation credit accrues as elapsed wall-clock delta × selected speed, capped by existing backpressure. The actual simulation must still finish every authoritative day; host arithmetic isn't a device speed guarantee.
- Research earns integer work on each eligible completed day. Each school tier is keyed once, not per building; all four may progress concurrently. Ordinary completed schools require structural operation and a living population, whereas practical specialist schools require actual recorded mentor staffing. This existing distinction was preserved; no invented class, research point, or new staffing rule.
- No active school: 100 fallback work/day; no institute acceleration; one point at 91,250 days (250 years).
- Starter: 100 work/day; one point at 12,775 days (35 years).
- University: 100 work/day; one point at 5,475 days (15 years).
- Intermediate existing elementary 30 and high 25 years are not new user-specified values; unchanged.
- Institutes do not earn their own points. The strongest completed operational institute contributes 3%, 10% or 20% additional school work/day, capped at 20%, not stacked. Population zero pauses all. Partial earned work persists; ordinary unstaffed means no attendance, not a second phantom school clock.

| Clock | No bonus / first point days | +3% | +10% | +20% | Nominal 1× no boost |
|---|---:|---:|---:|---:|---:|
| No school | 91,250 | 91,250 | 91,250 | 91,250 | 150h |
| Starter | 12,775 | 12,403 | 11,614 | 10,646 | 21h |
| Elementary (existing) | 10,950 | 10,632 | 9,955 | 9,125 | 18h |
| High (existing) | 9,125 | 8,860 | 8,296 | 7,605 | 15h |
| University | 5,475 | 5,316 | 4,978 | 4,563 | 9h |

The absence of a school resumes the independent fallback work; adding one pauses fallback and resumes its previous school work. A duplicate day cannot double credit. No simulated 250-year full city campaign is claimed.

## Full current development catalog

Actual independent full city owner: 93 families, 88 playable, 5 reference-only, 20 branches. All 93 costs are integers in 1–5 (20 cost1, 13 cost2, 13 cost3, 17 cost4, 30 cost5); 72 have explicit ordered prerequisite families; each chain is acyclic, existing, and nondecreasing in era. Fresh points 0; no early purchase. One paid family unlocks exact related plans; existing schema4 retains legitimate prior charges and prevents double purchase. 20,000 nodes / 500 branches are supported synthetic capacity bounds, not current content counts.

## Actual tests

- `CITY_CALENDAR_RESEARCH_QA checks=654 failures=0`: all 91,250 fallback days, no premature awards, 12,775-day multi-tier threshold, institute nonstacking and exact integer speed, school loss and extinct population, 180-second civil month, save migration and historical charge validation. Fixture catalog subset has 69 families, separate from full current catalog above.
- `CITY_PRACTICAL_SCHOOL_SESSION_QA checks=16 failures=0 active=2371 built_day=3`: completed real paid specialty school with genuine all-adult founders, no invented pupils or mentor and no unsupported point clock; actual save/restore deterministic.
- `CITY_PRACTICAL_SCHOOLS_QA checks=301 failures=0 used=9 pupils=96 mentors={agronomy:7,carpentry:11,masonry:9}`: named staffed education shifts and genuine prior work in controlled actual-owner fixture; shared tier clock nonstacking.
- New isolated read-only regression `RESEARCH_TIER_LIVE_QA checks=767 failures=0`: genuine 30 founders and finite resources (298 opening/gather receipts), both ordinary starter hearths paid using real material and elapsed work/crew. First completed day3, two completed by day7; each active day adds exactly 100 work even with two operational sites. Day7: starter500, fallback200, all other tiers0, points0, actual teacher assignments0, actual production receipts318. Full city snapshot restored exactly after JSON numeric normalization (serializer represents numbers as float, owner restores whole integers). No balance, attendance or stock fabricated.
- New isolated test also integrates all 12 actual variable-length civil months at speeds 1/2/3/4/5/8/30/120, checking 180/speed seconds/month. At120× nominal month is1.5s, year18s, starter10.5min, university4.5min, fallback75min; these are arithmetic thresholds, not a phone performance test.

Run new test in an imported exact developer project stage:

```sh
godot --headless --path world_generation -s res://game/tests/verify_research_tier_live.gd
```

The new test extends existing actual material/terrain fixture `verify_commissioned_wrought_iron.gd`; copy it into game/tests. No runtime patch recommended because specified rates, ordered costs and same-tier stacking already match.

## Limitations

Production receipt cap remains 100,000, and actual unaided progress requires 91,250 completed daily ticks. One survival receipt/day would alone consume 91,250 slots; initial 99,993 remaining gives a theoretical 8,743 other slots, not a campaign forecast. Other receipts, job/owner history caps, survival, housing/workforce, attendance, and device calendar backpressure can halt far sooner. Ordinary school research does not imply staffed daily classes. No native 3GB Android long-horizon campaign, real FPS, thermal, or complete 20,000-tech catalog proven.
