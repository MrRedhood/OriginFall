# District zoning annotations

OriginFall now has a Cities-style district planning option in **Plan → Zones**, while preserving the independent tile construction authority and barter/trade economy. This is deliberately a manual planning annotation system, not an automatic city-growth, tax, land-value or zoning-demand simulator.

## What actually works

- Five distinct categories: Residential, Commercial, Industrial, Office and Municipal. Select category, capture a camera-center first corner, move to the inclusive opposite 1m tile and review. Zone sizes must be 1–32 tiles per side; oversize or out-of-world footprints are rejected, never silently clamped.
- Real completed-day site review uses the construction owner's existing occupied-center index, exact reserved tile rectangles, conservative legacy footprint checks, and strictly positive shared edge with a completed maintained **dirt road**. Corner-only contact, a planned or unusable road, and footpaths do not qualify. The existing research gate naturally means Stone Age zones cannot be invented before road access.
- If road frontage is available, up to 1,089 grid-corner and 1,024 tile-center terrain samples check actual dryness and a maximum 12° local slope. This is a planning survey; every later ordinary Build command must independently pass its valid building-specific placement, clearance, research, materials and labor requirements.
- Save reviewed zones only with a fresh, matching review. Zone overlap, stale day, occupied sites, wet terrain and steep ground are rejected. Editing a selected zone preserves its ID and revalidates the chosen rectangle/category. Removal affects annotations only. No buildings, refunds, stock, jobs or population are created.
- Sparse registry: maximum 128 zones, no global tile array. A local inspection projects up to 24 nearest annotations within 200m with green housing, blue commerce, ochre industry, violet offices and teal municipal outlines. Color indicates category, not an operating service. Uses the existing bounded terrain-following preview; no new runtime art asset.
- Saved nonempty zones are optional validated view state with exact world seed, monotonically increasing bounded IDs, categories, rectangles, last edit day and strictly nonoverlapping records. Older ordinary saves do not need migration. An annotation can remain if a road is later removed or a normal building occupies that land, as it grants no construction privilege; fresh edits require fresh valid site review.

## Verification

Host Godot 4.8 staged runtime: `CITY_ZONING_QA checks=43 failures=0`. A test-only Neolithic era fixture buys the actual ordered transport research, supplies finite road materials and completes a real maintained road via five requested crew. Tests cover 1m inclusive rectangles in both directions, all categories, actual positive shared edge, planned/corner-only/occupied/wet/steep/stale/overlapping blockers, edit and removal, 128/129 annotation cap, normalized save restore and malformed data rejection, actual Plan controls, color-coded terrain-following outlines, and identical untouched resource and construction ledgers before/after zoning.

Host full staged real-menu test: `CITY_ZONING_PANEL_QA checks=16 failures=0`. Actual seeded 30-person settlement, Plan → Zones in compact 640×320 at 0.75 UI scale, 48px review controls and genuine no-road gating. A clearly labeled QA-only historical annotation fixture verifies the actual checksummed world Save and Load actions, exact normalized state and tamper rejection without changing population or construction. The fixture is not a player bypass of road eligibility.

Physical Android testing and full combined CI remain separate. No authored assets were added, altered or removed for zoning.
