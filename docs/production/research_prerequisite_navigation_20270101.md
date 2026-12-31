# Research prerequisite navigation (2027-01-01)

Actual OriginFall Technology research modal, current local main candidate
feaa421, Godot 4.8. This change makes long research chains easier to navigate
on Android without changing research definitions, point costs, clock yields,
purchased families, saved data or any building authorization.

Selecting a playable locked family with a genuinely unpaid immediate prior
now exposes one "Prerequisite" button in the existing footer. The authoritative
research query supplies the exact missing family ID. The read-only action
revalidates the selection against the current research provider, resets the
category/branch/status filters and opens exactly that prior's card; its
search uses explicit `id:<family_id>`, not a fuzzy title match. A player can
continue backward through multiple tiers. The original Spend points button
remains separate and governed by existing requirements. Already-paid
prerequisites, first-tier families, unavailable targets and reference-only
families do not expose a misleading navigation shortcut. No research or
inventory transaction is invoked.

Verified locally on exact feaa421 runtime code, existing imported legacy
project assets:
* CITY_CALENDAR_RESEARCH_QA **549/549**: exact unpaid prerequisite identities
  over catalog pages; exact, prefix and empty ID lookup; no mutation; preserved
  old saves, ordered purchase rules and education clocks.
* CITY_TAX_DECISION_QA **60/60**: actual seeded new game, 30 founders and real
  research UI. At compact 640×320 an actual physical-coordinate touch/click
  navigates Advanced Medicine → Intermediate Medicine. At wide 960×600
  another physical click reaches Novice Medicine; the button is then hidden.
  Both button hitboxes are fully on-screen and ≥47.5 physical pixels in each
  dimension. Filters are reset and exact family selected. Hidden stale action
  does not change selection; research and production snapshots remain identical.
  The later existing actual Cloth Currency purchase removes the inherited
  prerequisite button from locked Metal Coins while remaining era/point
  requirements are preserved. Trade-only OriginCoin remains tax-free.
* Combined 609 assertions, zero failures. These are host headless game/UI
  regressions, not Android physical-device certification.

No asset changes or deletions, no extra schema, no newly unlocked research.
