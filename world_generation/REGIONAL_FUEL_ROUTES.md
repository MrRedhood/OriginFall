# Regional finite timber to green firewood (464 authored recipes)

The approved canonical resource records identify fir_log, larch_log and
breadfruit_tree_log as wood/fuel resources. All three already have exact
native finite whole-tree gathering mappings and natural habitat placement,
but no early fuel conversion. Added only the three missing exact routes,
using the established splitting recipe's conditions and stock accounting.

| New recipe ID | Input | Output | Loss | Existing available station/era/knowledge |
|---|---|---|---:|---|
| split_fir_log | Fir log ×10 | Green firewood ×8 | 2 | Primitive Wood Splitting Yard BLD-000133; Stone Age; wood.basic |
| split_larch_log | Larch log ×10 | Green firewood ×8 | 2 | Same |
| split_breadfruit_tree_log | Breadfruit tree log ×10 | Green firewood ×8 | 2 | Same |

Minimum 2 game hours, 3 person-hours, up to 2 workers, unchanged from
existing split_oak_log. Quantities are abstract conserved game stock
units, not physical mass or real-world processing instructions. The wood
can continue through the existing finite green-to-dry firewood chain. No
additional assets, resources, stations, technology grants, player
entitlements, gathering routes, environmental behavior, or owner systems.

Current catalog: 464 authored definitions over 2,368 existing resource
IDs (84 Stone Age, 141 Neolithic, 332 distinct products, 276 external leaf
IDs, no dependency cycles). 460 exact terrestrial station recipes across
73 station types; 4 off-world recipes excluded. Existing service-blocked
station/recipe coverage unchanged. Existing catalog 461 SHA-256 is
64a1afe52c90fe22408774aa720a9c556f7b9c3548aaf85157219b6235b1fdca.
It is retained verbatim as a third exact development ancestor beside 364
and 457; the new three-ancestor compatibility manifest SHA-256 is
9f8ba971078babd25c44bd612b94242ded6595c653a9cbcd972bfcb099c22c44
and is 139,905 bytes within the existing 256 KiB bound. Schema and
all historical canonical records are unchanged. Current catalog SHA-256:
75566e7d4061767d5a18ff68d987c4046d02088a81980f208b32ece54c9f8007.

## Actual verification

The ordinary independent-session fixture begins with zero inventory and no
development stock grants. It finds three genuine native trees:

| Asset/source | Exact reference source ID | Actual finite whole-tree receipt |
|---|---|---:|
| PLT-000157 Fir | PLANT:20261227:35316367:68323500 | 240 fir_log |
| PLT-000159 Larch | PLANT:20261227:35316368:68323495 | 240 larch_log |
| PLT-000021 Breadfruit | PLANT:20261227:68827762:115575381 | 240 breadfruit_tree_log |

All three are actual suitable seeded terrain (boreal taiga or rainforest
valleys); remote collection rejected and repeated whole-tree harvest
rejected. A real yard is constructed using actual seeded river materials
and harvested oak/branch receipts. Three actual chosen jobs each reserve
10 exact timber units, reject duplicate start while the station is busy,
survive a pending combined save/reload, then produce eight green firewood
after elapsed game time. Combined result: 24 green firewood, 230 remaining
units of each source timber, exactly six accounted loss units, no repeated
output on subsequent day. All external credits have actual gather/loose
owner receipt provenance. Actual world-guide panel searches each exact ID
and displays the input, output, loss, station and time prerequisites.
The test passed 60 checks.

Exhaustive 464-route fixture test passed all authored recipes. Exact
364/457/461 progressed and mid-hour migration retained complete state and
rejected new jobs under old digests and changed historical semantics.
Station suite passed 209 checks; construction suite 599 checks; historical
combined save recovery 55 checks; exact genuine prior flora-generated
save and new flora replay suite 8,477 checks. These are headless Linux
functional tests, not physical Android performance measurements.

## Other audited gaps deliberately not added

Wild tropical fruit (baobab, marula, wild mango) has no existing drying
route, but the canonical generic dried-fruit output requires Neolithic
era and food.preserve. No new variants or era unlock claimed here.
Available raw river stone/sand/clay has no verified exact early
manufactured generic stone/aggregate output ID to justify new conversions.
Acorn and hazel-rod harvest mappings remain absent; coconut edible stock
is not silently interpreted as a whole husk. Player farming, edible
animal products, marine plant harvest, raw-water potability and current
Neolithic progression remain separate prerequisites. No speculative
resource conversion, unsupported real-world recipe, or feature quota fill.
