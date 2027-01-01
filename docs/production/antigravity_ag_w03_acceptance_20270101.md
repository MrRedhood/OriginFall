# AG-W03 mature-forest review and bounded live integration — 2027-01-01

## Standalone proposal

Antigravity's exact commit `c892fa2875382274ec90f903916618fb858b392e` includes `ag_w03_sustainable_forest.py` and four tests. All four original tests pass. The proposal captures useful intended design rules: finite tree material, no felling immature trees, known workers and day allocation, replanting with owned propagules and mature-tree reserve.

The standalone model is not a game owner. Its authoring fixture uses `pine_log` as a seed/sapling species ID, accepts stand coordinates, initial age and stock from the caller, allows partial mature-wood extraction without felling, and maintains an independent sapling inventory. That is not interchangeable with OriginFall's named plant stock or exact ordinary whole-tree transfer. An additional isolated adversarial probe confirmed that recomputing the prototype's digest after raising an already harvested tree to 100,000 wood and erasing its used-worker day is accepted; the same worker can then harvest again. This is not sufficient for authoritative integration.

## Actual existing ecology retained

The existing `OriginFallPlantEcology` and `NaturalGathering` already enforce finite canonical named timber, complete-tree felling, actual mature stage, species maturity/lifespan, climate stress/dormancy, local finite natural seed-bank depletion and delayed regeneration, occupied-ground guards and source-credit conservation. The existing plant ecology regression passed: 293 morphology profiles, wheat 105 days/apple eight years/Scots pine 30 years, finite seed/wood, no duplicate stock, climate death, save/budget continuation and forged stock denial. No second forest owner, source pool or inventory was imported.

## New optional selective felling

The actual selected-plant profile in V2 now exposes **Fell selectively (retain 2 nearby trees)** alongside ordinary felling. This uses the existing independent session dispatch and canonical whole-tree wood receipt. It is opt-in, so ordinary wood collection and construction clearance retain their current mechanics.

- A bounded lookup of the existing materialized ecology patch index finds two distinct actual mature timber sources inside 96 metres of the selected source, with positive remaining wood and an exact eligible timber binding. Unmaterialized art, saplings, depleted/felled trees and unknown IDs never establish the reserve.
- If two such neighbors cannot be witnessed, selective felling refuses without credit or target-tree mutation. The action does not create/register substitute neighbors or treat a generic forest visual as a stock pool.
- On acceptance the existing atomic whole-tree transfer credits the exact owned timber once, removes only the selected tree and preserves both witnessed neighbors. Optional sorted receipt provenance records their actual IDs and generation. Save validation checks exact distinct source identities, range, actual timber lane and possible observed maturity chronology, preserving existing source-credit accounting.
- This is a local manual protection choice based on current registered living timber, not a global biodiversity guarantee or a recreation of every historical weather/stand event. It does not change species, grant automatic saplings or create forests.

The focused V2 test uses actual seed 20261230 and three real procedural timber identities. It exercises the actual asset profile panel button and selected-plant queue, then dispatches that exact queued selection through the independent session. Accepted selective felling grants one exact existing 240-log tree lot, retains two real mature trees, refuses the next selective fell when the floor would be breached, rejects forged witnesses and restores the saved source. Ordinary felling of another tree still produces its own finite 240-log lot. The test deliberately avoids a full rendered world scene: physical mobile UX/performance and new named forest worksite are unverified.

## Still required for full AG-W03 closure

The prototype's named stand-worker queue, deliberate planting from exact owned sapling/seed stock, configurable reserve policies, sustainable stand allocation and dedicated forestry building operation are not fully integrated. Implement those as extensions of the existing plant ecology and actual citizen workday, not as duplicate trees or a separate sapling ledger. Verify real planting material identity and placement, climate growth over the actual species timeline, site occupation, age/sex-independent worker availability, one daily shift, named receipt/save cross-owner validation, floor scope and regeneration; then expose forestry building control and compact V1 proof. Mark this as verified **partial integration: selective mature-tree reserve**, not completed full forester simulation.

Final actual focused result: `SELECTIVE_FELLING_QA checks=22 failures=0 selected_units=240 retained=2 ordinary_units=240` in both developer and compact V1 content policies. Exact same-ID replay, conflicting-mode rejection and future-generation tamper checks added after initial 19-check run.
