# Runtime resource and recipe source-chain evidence (2027-01-01)

This is a read-only guide enhancement against the exact immutable current
catalog/source code from main f2f15cf (runtime f218801; compatible current
main 9c73c1f). It addresses Antigravity's reconciled upstream-acquisition
finding without changing a resource, recipe, technology, price, building,
save, or work authorization.

## Player-facing result

* Resource cards still distinguish available owned stock (excluding
  reservations), conditional acquisition mechanisms and reference-only
  identities. If an implemented route or recipe exists but no complete
  abstract source-chain witness is found, the guide labels that explicitly.
  Legitimate existing stock remains usable and displayed separately even
  when no abstract chain exists.
* Recipe cards show whether the exact recipe has an executable construction
  owner; for executable recipes with unwitnessed inputs the card lists the
  exact canonical unresolved immediate input IDs. An executable recipe's
  input-chain evidence is not an unlock, nor is the converse of an owned
  stock shortage. Reference-only recipes remain references even if their
  hypothetical inputs have abstract paths.
* Witness scope is expressly abstract: no guarantee of quantities,
  research, terrain/site, staffing, elapsed time, hardware, or construction
  material bootstrapping. A missing/unsupported owner/world gives an unknown
  (null) witness. This view never credits inventory or dispatches work.

## Implementation and memory

The lazy supply-coverage model derives direct edges from the existing source
route index, uses exact existing `Playability.executable_recipes` construction
owner links, and computes the same monotone fixed point as the independent
compiler. It retains one active world-scope set of reachable resource IDs
and one exact executable recipe-ID set; it does not load a compiler report,
fixture, asset pack, or extra runtime database. Weak owner identity, immutable
catalog digests/fingerprint, tile mode, flora revision, city mode and legacy
sphere state control cache invalidation. Lazy hidden guide binding unchanged;
UI refresh uses cached immutable evidence, not a new solve per frame.

Host Godot 4.8 diagnostic run for current actual V2 catalog:
- Lazy construction 24–72 µs; first query including preexisting source-index
  generation and owner fingerprint 211,456 µs.
- Once the source index and owner fingerprint were already resident, first
  witness query 101,897 µs; 1,000 cached recipe queries 9,331 µs.
- Actual retained Godot static allocation increment attributable to the witness
  sets approximately 128,636 bytes in this isolated measurement (634 reachable
  IDs and 761 executable recipe IDs, one build).
- These are host diagnostic observations, not physical Android FPS/RAM
  certification or a guarantee on slower devices.

## Verification

Actual Godot 4.8 source/data stage:
- `CITY_PLAYABILITY_QA checks=17146 failures=0` including every 2,583 resource
  witness and all 855 recipe executability, input-witness and exact unresolved
  immediate-input arrays against the unchanged independent fixed point.
  Counts stay 857/1507 operational/reference plans, 761/94 executable/reference
  recipes, 868/1715 conditional/reference resource identities, 88/5 research
  families, 33/9 technology tokens, 634 abstract source-chain witnesses. Exactly
  234 conditional stock identities and 325 executable recipes lack complete
  abstract acquisition witnesses; this does **not** reopen ordinary building
  stage-material gaps. Checked-in compiler fixture digest unchanged:
  c802f0d88530697b289199eac9998a0aa8b228f321dfec091a227469cc05ca5e.
- Real resource and recipe guide tests distinguish incomplete, witnessed and
  reference-only content; list immediate unresolved IDs; recognize three
  explicit QA owned units without fabricating source evidence; repeated live
  refresh does not recompute or mutate stock; alternate owner, generation
  revision changes and missing owner invalidate/reject stale evidence.
  All pre-credit full production and construction snapshots unchanged.
- `CITY_RESOURCE_SUPPLY_QA checks=281 failures=0` exact existing legacy and
  current source routes, stock reservations and actual guide navigation.
- `LAZY_GUIDE checks=13 failures=0` existing list sorting/filter equivalence;
  hidden binding 43 µs vs 109,097 µs eager catalog projection on this host.
- Full-scene `verify_recipe_workflow.gd` was not completed in this minimal
  stage because its root planet-preview scene was omitted. Parent full-stage
  integration/CI verification remains separate; no physical Android test
  claimed.

No source assets or archives changed. No gameplay acquisition was newly
enabled; the remaining upstream gaps are now explicit rather than hidden.

### Dot full-stage repetition
Actual recovered legacy Godot stage: `CITY_PLAYABILITY_QA` 17,146/17,146, `COMPLETE_ASSET_GUIDE_QA` 13,874/13,874 (4,275 profiles), `RECIPE WORKFLOW` 1,750/1,750, dependency guide138/138, resource supply281/281, lazy hidden bind13/13. Unchanged compact compiler ledger. No new live availability, no physical device performance claim.
