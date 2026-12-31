# Independent preview – Raised Basket Cache
## Scope and ownership
Only completed, operational **BLD-000021** instances support the local dry-stock function. The existing actual Stone Age definition has 25 abstract stock units capacity. Other storage exteriors and catalog roles are intentionally not activated by metadata alone. No warehouse logistics, preservation/spoilage, NPC conscription, workers, transport networks, or real-world mass/volume conversions are implied.

A deposit moves 1–10 previously owned units of a supported compact Stone Age stock onto that cache's lot receipt in the existing production ledger. The receipt uses the namespace `cache:<exact-instance-id>:<monotonic-global-deposit-serial>`. That receipt's reserved status removes the units from the global *available* pool: construction, craft and stock-target automation cannot consume them. Retrieval releases the exact whole lot once, with no new external receipt. Capacity, reach (160 m), operational condition, settled game-day boundary, canonical resource ID, exact next serial, and current global availability are rechecked at commit. Missing, stale, full, distant, unsupported, damaged/uncompleted, duplicate, and overflow transfers fail without a stock grant. Mixed stock lots are allowed but each lot contains one resource. A full global stock pool blocks retrieval and retains the original local lot. Compact dry resources are intentionally narrow: canonical Stone Age nuts/seeds category, specific branch/twig/fiber/leaf/pebble/flint/dry-firewood/dried-forage/cordage IDs; not liquids, bulky logs, or arbitrary unapproved material. No NPC action or OriginAI command is added.

Storage is not a second stock owner. The construction-side active lot index and next serial are derived from the authoritative production reservation ledger when the owners restore. No additional duplicated balance is serialized. Restore rejects orphan IDs, invalid lot shapes or resource types, missing serials, nonmonotonic times, receipts predating completed structure stages, invalid receipt states, and active capacity overflow. Production's existing conservation audit independently reconciles stock; only the validated `cache:` namespace is a permitted additional construction-owned receipt in the independent-session crosscheck. Legacy saves with no storage receipts reconstruct an empty index. Older binaries without storage support intentionally reject a save with new cache receipts rather than silently lose its stock. History shares existing production receipt cap; no unbounded new queue. Active view is bounded by 25 one-unit lots/cache and at most 30 eligible current choices.

## Player experience
Build a Raised Basket Cache using normal actual staged construction. Select the finished cache in Projects. The local cache section exposes available compact material selection, amount, exact stored-lot selection and retrieve action. Both commands are dispatched through the actual scene using trusted camera location and day, and the production owner revalidates everything. No direct player-supplied coordinates or external stock grant. Buttons have physical-screen-aware touch target sizing. Needs lists actual cache counts, stored totals, full warnings and direct navigation to a specific cache; global ready stock counters stay unchanged except legitimate transfers. A full cache is an additional need, not a fabricated settlement.

## Verification
- Godot 4.8 check-only succeeded for all modified and new scripts.
- Actual owner fixture: 54/54 assertions. Canonical building stages, two independently capped caches, remote/duplicate/cross-cache/wrong-material rejection, exact conservation, full local/global rejection and retained escrow, JSON roundtrip + serial, orphan and overfull receipt rejection, legacy empty state.
- Actual independent scene: initial full 76/76 assertions including 47 original owner assertions + 29 active scene assertions. Real seed, valid terrain/vegetation-clearance assessment, explicit development-only stock receipts, three game-days construction, operational cache, actual physical click transfer and return at 640×320 & 1600×720, JSON session restore, corrupted lot atomic rejection. This is a host headless scene test, not physical Android.
- Additional adversarial owner suite verified after that actual scene run (54/54).
- Existing construction regression 599/599 verified, including real terrain, inventory and imported exterior roles.
- Exact full expanded 83-check and graphical Mesa software run tracked separately in the candidate's logs; no physical-device FPS claim.
- Final complete headless **83/83** passed (54 owner + 29 scene), production save hash `4fdc3c54b1e3d4153103b4efc0f2f774335f85011ec9f6f6cb3cb5ebc3b400a9`.
- Actual graphical Godot 4.8 Mesa GLES3.2 llvmpipe **76/76** passed (original owner set + same 29 scene assertions), same production hash. Inspected actual physical 640×320 and 1600×720 screenshots showing five deposited hazelnuts, tenable touch-sized retrieve/store targets, and exact HUD available hazelnuts dropping from 35 to 30. The test pauses and jumps to the cache; the terrain background is at its asynchronous boundary, not a screenshot of fully loaded all nearby chunks. This is a software GLES host result, not Android hardware performance.
- Existing local water **141/141**, Needs **126/126**, Workbench Theme **423/423** all passed.

## Per-store exact incoming filters (31 December 2026)
This policy extends the later independent-city storage implementations (operational
basket/warehouse/granary/specialized store/market/yard/depot definitions already
supported by the local storage owner), without adding a new storage asset,
resource, currency charge or stock balance.

- At a completed, operational store within the existing 160 m interaction
  distance, Projects → Local storage → Incoming filter lets the player maintain
  up to eight distinct exact eligible resource IDs for that physical store.
  The compact touch controls use the bounded currently owned/held/configured
  resource picker, add/remove one item at a time or clear all; an empty filter
  means all goods normally eligible for that store. The picker does not expose
  undiscovered/unowned catalog entries. Existing fixed storage-type eligibility
  and capacity are still enforced.
- A filter is checked before a fresh manual deposit or local/regional cargo
  destination reservation. Automatic replenishment waits while the destination
  excludes its resource and displays that reason; clearing/adjusting a filter
  resumes normal eligibility on the next eligible workday. No new workers or
  routes are invented.
- Changing a filter never retrieves, destroys, moves or reclaims historical
  lots. Existing physically held stock, existing reserved incoming cargo and
  physical cancellation returns retain their original rights. Market ration
  release and outgoing source policy are not modified. Capacity remains in
  the existing abstract stock units, not the kilograms used by other games.
- A sparse additive construction snapshot section `storage_filters` contains
  only policy ID `exact-incoming-allowlist-v1` plus nonempty sorted allowlists,
  capped at 1,024 configured sites / eight resources each. No section is
  serialized when no filter is configured; legacy saves remain unchanged.
  Current restore validates real completed/repairing supported store IDs,
  canonical eligible resources, unique sorted IDs and bounded shapes before
  publishing any owner state. A policy-bearing save should not be downgraded
  to an older binary that does not understand incoming filters.

Verification on the actual 1a6321f7 baseline with the above patch, Godot 4.8
headless, code-only sparse checkout:
- Storage local haul owner: **326/326**, seven actual jobs. Invalid/remote edits,
  independently specialized physical stores, new manual deposit/haul rejection,
  authorized finite deposit/whole-lot retrieve, committed queue and outbound
  grandfathering, cancellation return after filter change, automatic refill
  wait/resume, exact saved policy and malformed restore rejection.
- Ordinary historical city local-haul session: **43/43**. Actual 640×320
  touch-sized filter controls submitted real commands; normal save/restore at
  in-transit boundary and budget-one vs ordinary replay retained the policy and
  delivered exactly 12 gathered oak branches; all 30 residents survived and
  production conservation audit passed.
- Additional independent regressions: storage **104/104**; replenishment
  **160/160**; starter-market distribution **178/178**; original basket
  **83/83**; regional haul **148/148**.

These are owner and host headless results, not a physical Android FPS or layout
certification. No new model or archive changes were required.
