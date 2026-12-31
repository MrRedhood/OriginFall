# Demographic cohort planning

The existing settlement workforce/staffing report already exposes authoritative birth/death history, age stages, permanent and interim family-space capacity, housing shortage, actual school attendance and next-day education eligibility. This addition provides deeper city-builder demographic inspection without introducing another simulation owner.

- Twelve living age bands (0–5, 6–11, 12–17, 18–29, 30–39, 40–49, 50–59, 60–64, 65–69, 70–74, 75–79 and 80+) reveal age concentration.
- Current largest adult five-year and older (60+) cohorts are derived from the compact authoritative living-resident visitor. The report includes temporarily withholding adults and excludes all deceased identities. If the age-band total differs from the authoritative population, the cohort section is omitted rather than displaying an invented value.
- Over the next 365 game days, the report counts birthdays reaching age 6, 18 and 60 **if those residents remain alive**. These are not predicted births/deaths, school attendance, workforce availability or retirement commitments. Existing school eligibility and housing reports remain separate.
- Tie-breaking is deterministic; no save schema, simulation state, resident records, job assignments, resource ledger, taxes, or new assets change.
- Existing scrollable Staffing modal and physical touch target remain in use, rather than adding another toolbar/button.

## Verification on staged Godot 4.8 host runtime

- `CITY_DEMOGRAPHIC_COHORTS_QA checks=26 failures=0`: actual canonical 30-person survival owner, explicit controlled age boundaries on the real visitor, exclusion of deceased identities, withholding adult included, stale/mismatched population rejected, exact next-year ages, repeated no-mutation and extinct cases.
- `CITY_STAFFING_PANEL_QA checks=57 failures=0`: actual menu-launched independent settlement, 640×320 and 1600×720 layouts at 0.75 UI scale, real input on 48px target, exact displayed cohort concentration and birthday counts, no full resident projection in aggregate mode, existing supply/immigration controls and return to Residents preserved.

Physical Android testing and combined CI remain separate. This is descriptive planning, not a predicted mortality engine.
