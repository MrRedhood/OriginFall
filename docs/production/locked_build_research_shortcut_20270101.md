# Locked operational building → exact Research shortcut (2027-01-01)

Verified source: main 70bf32a (identical local tree d134739), Godot 4.8.
Locked build cards already named their required family but made players close
the catalog, open Research, and manually find that family. This update
reuses the disabled Preview action slot for a single touch-sized Research
button only when the actual locked building has an unpaid operational
research family. The exact stable gate is derived from the existing
research owner's gate map, purchased ledger and verified playable entry;
a reference-only design inside an otherwise playable family cannot expose
this shortcut.

The shortcut revalidates the current catalog binding, selected card and
gate before dispatch. The research modal preflights the exact family ID
through the existing authority, resets unrelated filters and opens exactly
that family's details. It does not submit the spend-points command, place
a blueprint, change an unlock, or generate stock. Unknown, empty, stale
and reference-only actions fail closed. Already-paid families no longer
return a locked gate. Actual ready cards retain the existing Preview action;
cards with no real unpaid family retain their ordinary disabled lock state.
No extra card height, atlas changes, construction costs, save schema or
economic systems are introduced.

## Local checks

* CITY_CALENDAR_RESEARCH_QA **654/654**, existing ordered research and
  35/15-year education clock, save/restore, all exact lock identities against
  actual research nodes, unknown ID rejected, and real paid Novice Medicine
  removes both clinic and herbal-workplace locked-family IDs.
* VIRTUAL_GAME_ENTRY_QA **210/210**, actual seeded game and 30 founders,
  all 2,364 building cards preserved, normal menu visibility/placement and
  asset guide checks, and real physical-coordinate activation of the locked
  clinic card at both 640×320 and 960×600. The button has ≥47.5 px in both
  dimensions and remains on screen. Both clicks open the exact Novice Medicine
  family with zero RP and disabled Spend points; the build catalog and
  construction panel close. Empty search, reference card, forged stale
  displayed family, unknown family and normal unlocked starter yard are
  independently exercised. Complete research, construction and production
  snapshots unchanged across all shortcut inspections.
* Total **864 assertions, 0 failures** on final runs. Initial QA had
  four reopening assertions fail because the test called the scene's
  nonexistent All HUD category (All exists only inside the browser);
  corrected to actual Services HUD navigation then gallery All. Final
  complete test passes; no failures suppressed.

These are headless host actual-world/physical-coordinate UI checks with
existing imported assets; no new Android physical phone certification.
