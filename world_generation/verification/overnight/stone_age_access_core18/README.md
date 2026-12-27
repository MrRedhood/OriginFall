# Core18 Stone Age optimistic static closure (developer diagnostic)

Exact frozen Core18 source, separately from the original Core17 diagnostic.
35 mapped player action records across 29 possible plant archetypes, 44
base candidate resource IDs, 23 optimistic graph-reachable Stone Age
recipes, 48 potential stock IDs, 11 graph-connected buildings/stations,
61 of the 84 Stone Age recipe definitions outside this optimistic closure.
Compared to Core17, the four added reachable IDs are split_ash_log,
split_elm_log, split_poplar_log and split_cedar_log. All four were
independently verified through real finite no-fixture source receipts,
actual completed Stone Age splitting yard and elapsed production in
the Core18 runtime test.

This static graph is only an optimistic developer dependency diagnostic.
It does not establish quantities, travel, simultaneous seed/habitat
co-location, weather, workforce, access, real siting, utility conditions
or actual station capacity. It is scoped to new revision-2 generated
worlds; historical revision-0 and published revision-1 worlds retain
their original source semantics. It changes no runtime data, player
permissions or stock, and is excluded from Android packaging.
