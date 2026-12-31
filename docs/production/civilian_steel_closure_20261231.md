# Industrial civilian construction stock — 31 December 2026

Three additive game-only recipes extend the existing paid Iron Bloomery and
Charcoal Yard (`BLD-930004`, exact original exterior preserved). They unlock
only after Industrial research grants `metal.civilian_steel`. The existing
finite river magnetite and dry-firewood/charcoal/wrought-iron supply chain
feeds the new abstract steel stock, then civilian structural beams and
reinforcement stock. Existing station admission, actual worker requests,
physical construction bills, reservations, elapsed work, wear, finite stock
and conservation all remain the original owners.

The commissioned site's original Iron Age definition and all historical
catalog fields remain byte-compatible. Its live guide profile describes the
new Industrial-only recipes and avoids promising a real metallurgical
process or powered industry. The game counts are abstract stock units,
not real-world engineering or manufacturing instructions. No new exterior,
source planet count, external stock credit, or currency is generated.

Exact compiler on main 6c4d0ae plus this additive change:
- 828 playable / 1536 reference-only building definitions unchanged (2364).
- 850→853 recipes, 753→756 executable recipe bindings, 97 reference unchanged.
- 860→861 playable resource routes, 1722→1721 reference resources.
- 31→32 playable technology tokens, 9 reference unchanged; research families
  87 playable / 6 reference unchanged. Three new recipes are linked to their
  real commissioned station and exact Industrial research branch.
- Abstract input-route witnesses 623→626.
- Operational definitions with missing input-route witnesses 47→41; missing
  plan-resource pairs 81→43. All 32 structural steel beam and six steel rebar
  pairs resolved. Six formerly blocked plan IDs now have complete abstract
  construction material routes: BLD-000191, BLD-000197, BLD-001083,
  BLD-001086, BLD-001088, BLD-001089. These are route-coverage counts, not
  guaranteed available quantities or automatic buildings.
- Remaining 43 pairs: glass pane 38, cast bronze 3, aluminum ingot 2.
  Glass needs a real alkali/sodium-carbonate supply (the now-witnessed steel
  construction no longer blocks its factory); bronze has missing finite tin
  and copper upstream supply; aluminum lacks a genuine active producer.

Host Godot 4.8 evidence:
- New paid physical construction/production owner fixture **70/70**.
  Explicit finite QA inputs only: 60 dry wood and 40 river magnetite; the
  actual charcoal and wrought-iron recipes produced intermediate stock;
  the new recipes produced four beams and four rebar. No finished stock
  was injected. Wrong station/era/technology denied; exact escrow/no
  premature output, completed restore, forged 850 digest rejected.
- Compiler **13642/13642**, source-chain witness626,
  manifest SHA256 93a6323c492892119bbf4f5ed94346bc8b4ba152f838d15777af1e3ece5440fd.
- Exhaustive production fixtures: **853/853**, 2582 resources, 594 products,
  zero cycles; additive replay zero failures.
- Compact history **82522/82522**, 24 exact byte-pinned ancestors, 89,644 bytes.
  850 predecessor SHA256
  7f9c351d1b793d645b63e606e64ae75fa89ae5239eb66934ac8acf772ee41fa1.
  Original earlier recipe data and ancestor fixture bytes are untouched.
- Both deterministic catalog builders reproduce their pinned outputs.

The focused fixture uses the real finite construction and production owners
with explicit test-only source stock, not a full ordinary named-citizen
Industrial playthrough. Original ordinary river collection/charcoal/iron
source proof remains documented in the noon sprint. No physical-device
performance certification is implied.
