# Exact local view-owner binding and stale-session rejection

This is an independently verified correction to the existing OriginFall
manual-workshop and living presentation seams, not a native integration or
new simulation service. The user requested that later OriginAI integration
be straightforward and that visuals remain easy to change. A view must not
silently read one world and label or control another.

## Reproduced defects (unmodified Godot 4.8)

The baseline fixture constructed two real, distinct PlanetWorld objects
from the reference atlas with the same seed (20261227), and set different
local anchors. The existing local building adapter accepted a construction
owner configured for the first world but projected against the second.
The valid original building BUILD-00000001 appeared at the second
world's relative coordinates [-39.999998, 2.100055, 30.000002], despite
being a record from the first owner's world.

The actual ConstructionPanel also accepted a construction owner linked
to an empty local production ledger, alongside an unrelated ledger with
23 explicitly supplied synthetic oak-log stock units. The panel displayed
"Oak log 23" even though the actual construction owner's stock remained 0.
Passing an already configured local stock-display provider for the wrong
ledger as the optional copy-only view parameter also reproduced the wrong
display.

The local building source remained usable after reconfiguring its owner to
a different world and stock ledger, incorrectly projecting a reused building
ID. The existing living source accepted a zero-limit snapshot after actual
reinitialization of its ecology owner for another world. These are identity
errors, not seed collisions or a need to generate another simulation.

## Corrected boundary

- OriginFallConstruction exposes two read-only boolean identity predicates
  (world and production owner) and one ephemeral binding revision. No
  mutable owner reference crosses the boundary. World equality means the
  exact configured object and expected seed, not simply equal seed values.
- Each successful construction configure increments that transient revision;
  even reconfiguring the same world and stock on the same instance invalidates
  existing local view bindings because stable construction IDs can restart.
  Revision is not saved, hashed or part of simulation state.
- BuildingViewSource (the existing explicitly local adapter) validates the
  exact world/owner pair at bind and each read, including catalog and
  zero-limit snapshot. A failed configure clears any previous binding.
  Stale snapshots fail closed in the actual presenter. Its generic
  bind_source(copy-only provider) protocol is unchanged: native-style views
  do not need local-owner methods or mutable state.
- ProductionViewSource adds an optional weak owner-identity predicate.
  The existing ConstructionPanel rejects a mismatching local ledger or
  locally injected stock-display adapter. At each relevant display/command
  read it checks ownership/revision; invalid state clears stale picker rows,
  stock/detail labels, site outline and action enablement, and removes the
  old dispatcher/context references. Only explicit valid rebinding restores
  a local display and command connection. External copy-only providers
  without local identity predicates retain the original presentation
  contract; they do not gain stock rights. The authoritative command and
  quote implementations are unchanged.
- LivingViewSource already enforced world/ecology/plant identity at initial
  configuration. It now rechecks the exact existing owner graph and seed at
  each wildlife and plant-stock projection, including zero-limit queries.
  Reinitializing the ecology with another world or plant owner cannot cause
  a stale view to read or label that other owner's state.
- Save restoration continues to validate fresh owners against the
  authoritative saved world/stock and then rebind the current presenters and
  workshop. No schema/version, receipt, clock, resource or biological state
  changed. No OriginAI source/repository accessed.

## Future integration notes

An eventual authorized adapter has to supply one coherent world/owner set:
a local geometry reference or equivalent read-only spatial projection, stable
IDs and versioned bounded view rows, the authoritative command/quote/context
system, and validated save/recovery ownership. The copy-only native-style
view interfaces remain independent of Rust/C++ internals and can be replaced
without editing mesh/UI layout code. Rebind all current handles and dispatchers
together when the authoritative world is replaced. Do not interpret the local
manual workshop as a second native civilization authority or merely attach a
second ledger without reconciling the owner graph. This patch intentionally
adds no hypothetical native ABI functions or reproduction/civilization logic.

## Verification

Godot 4.8 actual reference-world owners; 53 new checks, zero failures:
- same-seed different-world/same-catalog different-stock rejection;
- correct existing local and generic copy-only provider actual imported mesh
  and workshop label; no new required native-provider methods;
- failed bind clears older source, wrong locally injected stock adapter and
  later source reconfigure rejected;
- same-owner same-world configure and different-world configure invalidate
  the older local renderer; stale panel command dispatch count remains zero;
- explicit correct rebind restores the expected owner and real Oak log 23;
- real finite plant source inspected beforehand, stale world/plant owner
  reads subsequently rejected, correct life rebind accepted;
- exact authoritative stock and construction snapshots unchanged by all
  rejected view/command probes and valid display-only calls.

The preceding unmodified baseline log records every reproduced acceptance
and incorrect stock label as well as actual distinct world object IDs.
No physical Android performance is asserted.

Current unchanged regression gates also passed: building view boundary
46/46, 30-pack ticket cleanup 81/81, construction 599/599, production view
317/317 (10,002 actual job records), cardinal orientation 66/66, real
living view 195/195, independent session 32/32, save recovery 55/55,
actual recovery UI 11/11, actual menu save/load bridge 9/9, local water
service 141/141, construction clarity 32/32. The actual living-state
hash remained e6dc81f5fccc95a069b9f553de9e5b22a6ff03bbe5dd960acec1c057af80eb63.
